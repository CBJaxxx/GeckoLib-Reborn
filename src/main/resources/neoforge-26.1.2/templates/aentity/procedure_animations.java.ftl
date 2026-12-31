<#-- @formatter:off -->
package ${package}.utils;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Iterator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Decides what an animated entity's shared "procedure" controller plays.
 *
 * Every "play animation" block shares that one controller unless its controller name is one
 * of the entity's own. This class remembers which controller name asked for what, so that
 * stopping one name never cancels an animation another name started, and so that a looping
 * animation comes back once whatever interrupted it has stopped or finished.
 *
 * The server keeps the list of animations that were requested and not stopped yet, and syncs
 * the whole list. Clients compare it with the one they got before. Unlike a synced "last
 * command", that can't lose a play to a stop from the same tick, and a player who starts
 * tracking the entity later still gets the current state.
 */
public final class ProcedureAnimations {

	/** Animation name that means "nothing is playing". */
	public static final String NONE = "empty";

	/** A request repeated within this many ticks belongs to a procedure that runs every tick. */
	private static final int REPEAT_WINDOW = 2;
	/** How often the server re-sends a request that is repeated every tick. */
	private static final int REPEAT_SYNC_INTERVAL = 5;
	/** How long a client waits for the server's copy of something it already did itself. */
	private static final int ECHO_WINDOW = 20;
	/** Requests older than this were made before the client could see the entity. */
	private static final int RESTORE_AGE = 40;
	private static final int MAX_PER_CONTROLLER = 4;
	private static final int MAX_ENTRIES = 16;

	private record Key(String controller, String animation) {}

	private static final class Entry {
		final long id;
		final Key key;
		int refresh;
		long gameTime;

		Entry(long id, Key key, int refresh, long gameTime) {
			this.id = id;
			this.key = key;
			this.refresh = refresh;
			this.gameTime = gameTime;
		}
	}

	// Playback
	private Key current = null;
	private boolean needsStart = false;
	/** Null until the controller has found out, which needs the entity to be rendered. */
	private Boolean looping = null;
	private boolean restored = false;
	/** Loops waiting to come back, oldest first. True if it isn't known yet whether it loops. */
	private final Map<Key, Boolean> interrupted = new LinkedHashMap<>();
	private final Map<Key, Integer> lastRequest = new HashMap<>();

	// Server: requested and not stopped yet, oldest first
	private final List<Entry> active = new ArrayList<>();
	private long lastId = 0;

	// Client: the last list received, and local actions the server's copy is still expected for
	private String lastSnapshot = "";
	private List<Entry> known = new ArrayList<>();
	private final Map<Key, Integer> localPlays = new HashMap<>();
	private final Map<String, Integer> localStops = new HashMap<>();

	/** The animation being played, or "empty". */
	public String animation() {
		return current == null ? NONE : current.animation();
	}

	/**
	 * Handles a play (or, for "empty", stop) request made by a procedure on this side.
	 *
	 * @param tick     the entity's tick count
	 * @param gameTime the level's game time
	 */
	public void request(boolean clientSide, String controller, String animation, int tick, long gameTime) {
		String owner = clean(controller);
		String name = clean(animation);
		if (name.isEmpty() || name.equals(NONE)) {
			if (clientSide)
				stopOnClient(owner, tick);
			else
				stopOnServer(owner);
			return;
		}

		Key key = new Key(owner, name);
		// Names can be built at runtime, so don't let old ones pile up
		if (lastRequest.size() > 64) {
			lastRequest.values().removeIf(t -> tick - t > ECHO_WINDOW);
			localPlays.values().removeIf(t -> tick - t > ECHO_WINDOW);
		}
		Integer last = lastRequest.put(key, tick);
		boolean repeated = last != null && tick >= last && tick - last <= REPEAT_WINDOW;
		if (clientSide) {
			if (!repeated)
				localPlays.put(key, tick);
			play(key, repeated);
		} else {
			playOnServer(key, repeated, tick, gameTime);
		}
	}

	// ---- Playback, driven by the client's animation controller ----

	/** Whether the current animation still has to be started. Only true once per start. */
	public boolean consumeStart() {
		boolean start = needsStart;
		needsStart = false;
		return start;
	}

	public boolean isStarting() {
		return needsStart;
	}

	/**
	 * Reports what the controller found out about the animation it is playing.
	 *
	 * @param loops    whether it loops
	 * @param playOnce whether it ends by itself, as opposed to looping or holding its last frame
	 */
	public void update(boolean loops, boolean playOnce) {
		looping = loops;
		// Only a loop can come back or still be going on when the entity comes into view.
		if (restored && playOnce)
			finish();
		else
			restored = false;
	}

	/** The current animation ended by itself. */
	public void finish() {
		next();
	}

	private void play(Key key, boolean repeated) {
		if (current != null) {
			// Asking every tick is one continuous request: it doesn't cut off what has been
			// started since, it only plays (again) when nothing else is.
			if (repeated || current.equals(key))
				return;
			boolean sameAnimation = current.animation().equals(key.animation());
			interrupt();
			interrupted.remove(key);
			current = key;
			if (sameAnimation)
				return;
		} else {
			interrupted.remove(key);
			current = key;
		}
		needsStart = true;
		looping = null;
		restored = false;
	}

	/** Remembers the current animation if it loops. Of one controller name's loops, only the latest can come back. */
	private void interrupt() {
		if (looping == null) {
			interrupted.put(current, true);
		} else if (looping) {
			interrupted.keySet().removeIf(other -> other.controller().equals(current.controller()));
			interrupted.put(current, false);
		}
		if (interrupted.size() > MAX_ENTRIES)
			interrupted.remove(interrupted.keySet().iterator().next());
	}

	private void stop(String controller) {
		interrupted.keySet().removeIf(key -> key.controller().equals(controller));
		if (current != null && current.controller().equals(controller))
			next();
	}

	private void next() {
		current = null;
		needsStart = false;
		looping = null;
		restored = false;
		Map.Entry<Key, Boolean> last = null;
		for (Map.Entry<Key, Boolean> entry : interrupted.entrySet())
			last = Map.entry(entry.getKey(), entry.getValue());
		if (last != null) {
			interrupted.remove(last.getKey());
			current = last.getKey();
			restored = last.getValue();
			needsStart = true;
		}
	}

	private void stopOnClient(String controller, int tick) {
		lastRequest.keySet().removeIf(key -> key.controller().equals(controller));
		if (known.stream().anyMatch(entry -> entry.key.controller().equals(controller)))
			localStops.put(controller, tick);
		stop(controller);
	}

	// ---- Server ----

	private void playOnServer(Key key, boolean repeated, int tick, long gameTime) {
		current = key;
		Entry entry = null;
		for (Entry other : active) {
			if (other.key.equals(key))
				entry = other;
		}
		if (repeated && entry != null) {
			if (tick % REPEAT_SYNC_INTERVAL == 0) {
				entry.refresh++;
				entry.gameTime = gameTime;
			}
			return;
		}
		active.remove(entry);
		active.add(new Entry(++lastId, key, 0, gameTime));

		int ofController = 0;
		for (Entry other : active) {
			if (other.key.controller().equals(key.controller()))
				ofController++;
		}
		for (Iterator<Entry> it = active.iterator(); it.hasNext() && ofController > MAX_PER_CONTROLLER;) {
			if (it.next().key.controller().equals(key.controller())) {
				it.remove();
				ofController--;
			}
		}
		if (active.size() > MAX_ENTRIES)
			active.remove(0);
	}

	private void stopOnServer(String controller) {
		lastRequest.keySet().removeIf(key -> key.controller().equals(controller));
		active.removeIf(entry -> entry.key.controller().equals(controller));
		if (current != null && current.controller().equals(controller))
			current = active.isEmpty() ? null : active.get(active.size() - 1).key;
	}

	/** The server's list, in the form that is synced and saved. */
	public String save() {
		StringBuilder sb = new StringBuilder();
		for (Entry entry : active) {
			if (sb.length() > 0)
				sb.append('\n');
			sb.append(entry.id).append('\t').append(entry.refresh).append('\t').append(entry.gameTime).append('\t')
					.append(entry.key.controller()).append('\t').append(entry.key.animation());
		}
		return sb.toString();
	}

	/** Restores the server's list from {@link #save}, or from the plain name older versions saved. */
	public void load(String saved) {
		active.clear();
		active.addAll(parse(saved));
		if (active.isEmpty() && saved != null && !saved.isBlank() && saved.indexOf('\t') < 0
				&& !saved.equals(NONE) && !saved.equals("undefined"))
			active.add(new Entry(1, new Key("procedure", clean(saved)), 0, Long.MIN_VALUE / 2));
		for (Entry entry : active)
			lastId = Math.max(lastId, entry.id);
		current = active.isEmpty() ? null : active.get(active.size() - 1).key;
	}

	private static List<Entry> parse(String saved) {
		List<Entry> entries = new ArrayList<>();
		if (saved == null || saved.indexOf('\t') < 0)
			return entries;
		for (String line : saved.split("\n")) {
			String[] parts = line.split("\t", -1);
			if (parts.length != 5)
				continue;
			try {
				entries.add(new Entry(Long.parseLong(parts[0]), new Key(parts[3], parts[4]), Integer.parseInt(parts[1]),
						Long.parseLong(parts[2])));
			} catch (NumberFormatException ignored) {
				// Not something save() wrote
			}
		}
		return entries;
	}

	// ---- Client sync ----

	/** Applies what changed between the server's previous list and this one. */
	public void receive(String snapshot, int tick, long gameTime) {
		if (snapshot.equals(lastSnapshot))
			return;
		lastSnapshot = snapshot;

		List<Entry> entries = parse(snapshot);
		Map<Long, Entry> previous = new HashMap<>();
		for (Entry entry : known)
			previous.put(entry.id, entry);

		Set<String> stopped = new HashSet<>();
		for (Entry old : known) {
			boolean gone = true;
			for (Entry entry : entries) {
				// A new id for the same animation is a new request for it, not a stop
				if (entry.id == old.id || entry.key.equals(old.key))
					gone = false;
			}
			if (gone)
				stopped.add(old.key.controller());
		}
		for (String controller : stopped) {
			if (!isEcho(localStops.remove(controller), tick))
				stop(controller);
		}

		for (Entry entry : entries) {
			Entry old = previous.get(entry.id);
			if (old != null) {
				if (old.refresh != entry.refresh)
					play(entry.key, true);
			} else {
				if (gameTime - entry.gameTime > RESTORE_AGE)
					restore(entry.key);
				else if (!isEcho(localPlays.remove(entry.key), tick))
					play(entry.key, false);
			}
		}
		known = entries;
	}

	private static boolean isEcho(Integer localTick, int tick) {
		return localTick != null && tick - localTick <= ECHO_WINDOW;
	}

	/**
	 * Takes over an animation that was requested before this client could see the entity.
	 * Whether it loops is only known once it plays, so all of them are kept, and the ones that
	 * turn out to be play-once animations are skipped then.
	 */
	private void restore(Key key) {
		if (current != null)
			interrupt();
		interrupted.remove(key);
		current = key;
		needsStart = true;
		looping = null;
		restored = true;
	}

	private static String clean(String name) {
		return name == null ? "" : name.replace('\t', ' ').replace('\n', ' ').trim();
	}

}
<#-- @formatter:on -->
