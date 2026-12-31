import java.util.ArrayDeque;
import java.util.Map;
import java.util.HashMap;

/**
 * Plays out "play/stop animation" blocks on a simulated server and client, using the class the
 * plugin generates into workspaces. Run through tools/test-procedure-animations.sh.
 */
public class TestProcedureAnimations {

	/** Animations by loop type. Everything else plays once, for 10 ticks. */
	static final Map<String, Boolean> LOOPS = Map.of("sit", true, "dance", true, "idle2", true, "run", true);

	static int failures = 0, checks = 0;

	static class Sim {
		final int latency;
		ProcedureAnimations server = new ProcedureAnimations(), client = new ProcedureAnimations();
		int tick = 100, playedFor = 0;
		int starts = 0;
		boolean visible = true;
		ArrayDeque<String> wire = new ArrayDeque<>();
		Runnable tickProcedure = () -> {};

		Sim(int latency) {
			this.latency = latency;
			for (int i = 0; i < latency; i++) wire.add("");
		}

		void server(String controller, String animation) { server.request(false, controller, animation, tick, tick); }
		void client(String controller, String animation) { client.request(true, controller, animation, tick, tick); }
		void both(String controller, String animation) { server(controller, animation); client(controller, animation); }

		/** One game tick, with the client rendering the entity once. */
		void step() {
			tick++;
			client.receive(wire.poll(), tick, tick);
			tickProcedure.run();
			wire.add(server.save());
			if (visible) render();
		}

		void render() {
			// Same order as the generated controller predicate
			if (!client.animation().equals("empty") && !client.isStarting()) {
				playedFor++;
				boolean loops = LOOPS.containsKey(client.animation());
				if (!loops && playedFor >= 10) client.finish();
				else client.update(loops, !loops);
			}
			if (!client.animation().equals("empty") && client.consumeStart()) { playedFor = 0; starts++; }
		}

		Sim run(int ticks) { for (int i = 0; i < ticks; i++) step(); return this; }
	}

	static void expect(String what, Object expected, Object actual) {
		checks++;
		if (!expected.equals(actual)) {
			failures++;
			System.out.println("FAIL " + what + ": expected " + expected + ", got " + actual);
		}
	}

	public static void main(String[] args) {
		for (int latency = 1; latency <= 3; latency++) {
			String l = " (latency " + latency + ")";

			// #58: sit, jukebox placed -> dance, jukebox removed -> back to sit
			Sim s = new Sim(latency);
			s.server("sitting", "sit"); s.run(10);
			expect("sit plays" + l, "sit", s.client.animation());
			s.both("dancing", "dance"); s.run(10);
			expect("dance replaces sit" + l, "dance", s.client.animation());
			s.both("dancing", "empty"); s.run(1);
			expect("sit is back at once" + l, "sit", s.client.animation());
			int starts = s.starts; s.run(10);
			expect("the server's late stop doesn't cancel sit" + l, "sit", s.client.animation());
			expect("sit isn't restarted either" + l, starts, s.starts);
			expect("server agrees" + l, "sit", s.server.animation());

			// told to stop while something else was playing
			s = new Sim(latency);
			s.server("sitting", "sit"); s.run(10); s.server("dancing", "dance"); s.run(10);
			s.server("sitting", "empty"); s.run(10);
			expect("stopping sit leaves dance alone" + l, "dance", s.client.animation());
			s.server("dancing", "empty"); s.run(10);
			expect("stopped sit doesn't come back" + l, "empty", s.client.animation());

			// #58 / #55: a tick procedure that keeps stopping one name, on both sides
			s = new Sim(latency);
			Sim t = s;
			s.tickProcedure = () -> t.both("walkstop", "empty");
			s.server("click", "wave"); s.run(5);
			expect("tick stop leaves a right-click animation alone" + l, "wave", s.client.animation());
			s.run(15);
			expect("wave ends by itself" + l, "empty", s.client.animation());

			// blank names
			s = new Sim(latency);
			s.server("click", "dance"); s.run(5); s.both("", "empty"); s.run(5);
			expect("blank stop leaves named animation alone" + l, "dance", s.client.animation());
			s.server("", "sit"); s.run(5); s.server("", "empty"); s.run(5);
			expect("blank stop stops a blank animation" + l, "dance", s.client.animation());

			// #55: loop requested every tick, a trigger plays something else, all with the default name
			for (boolean onClient : new boolean[] { true, false }) {
				s = new Sim(latency);
				Sim u = s;
				s.tickProcedure = () -> { u.server("procedure", "idle2"); if (onClient) u.client("procedure", "idle2"); };
				s.run(10);
				expect("tick loop plays" + l, "idle2", s.client.animation());
				expect("tick loop is started once" + l, 1, s.starts);
				s.server("procedure", "wave"); s.run(latency + 3);
				expect("trigger interrupts the tick loop" + l + onClient, "wave", s.client.animation());
				s.run(20);
				expect("tick loop returns" + l + onClient, "idle2", s.client.animation());
			}

			// play-once requested every tick keeps replaying, as before
			s = new Sim(latency);
			Sim v = s;
			s.tickProcedure = () -> v.server("procedure", "wave");
			s.run(60);
			expect("play-once requested every tick replays" + l, true, s.starts >= 3);

			// switching states under one name
			s = new Sim(latency);
			for (int i = 0; i < 12; i++) {
				Sim x = s; String a = i % 2 == 0 ? "run" : "idle2";
				s.tickProcedure = () -> x.both("procedure", a); s.run(8);
				expect("state switch " + i + l, a, s.client.animation());
			}

			// a stop and a play in the same tick, both orders
			s = new Sim(latency);
			s.server("a", "sit"); s.run(5); s.server("b", "dance"); s.server("a", "empty"); s.run(5);
			expect("play then stop in one tick" + l, "dance", s.client.animation());
			s.server("b", "empty"); s.server("a", "sit"); s.run(5);
			expect("stop then play in one tick" + l, "sit", s.client.animation());

			// same animation again after it ended
			s = new Sim(latency);
			s.server("click", "wave"); s.run(20); s.server("click", "wave"); s.run(latency + 2);
			expect("a play-once animation can be played again" + l, "wave", s.client.animation());
			expect("and was started twice" + l, 2, s.starts);

			// procedures that run on both sides don't start it twice
			s = new Sim(latency);
			s.both("click", "wave"); s.run(25);
			expect("both sides start it once" + l, 1, s.starts);

			// the server's copies of older actions arrive after newer local ones
			s = new Sim(latency);
			s.both("a", "wave"); s.step(); s.both("b", "kick"); s.run(latency + 2);
			expect("late copy of an older play is ignored" + l, "kick", s.client.animation());
			expect("and starts nothing" + l, 2, s.starts);
			s = new Sim(latency);
			s.both("a", "run"); s.run(10); s.both("a", "empty"); s.step(); s.both("a", "sit"); s.run(10);
			expect("late copy of a stop spares what was started since" + l, "sit", s.client.animation());
			expect("without a restart" + l, 2, s.starts);

			// finish hands back to the loop underneath
			s = new Sim(latency);
			s.server("sitting", "sit"); s.run(5); s.server("click", "wave"); s.run(25);
			expect("loop returns after a play-once animation" + l, "sit", s.client.animation());

			// a player who arrives later
			s = new Sim(latency);
			s.server("sitting", "sit"); s.run(5); s.server("click", "wave"); s.run(100);
			s.client = new ProcedureAnimations(); s.run(3);
			expect("late viewer sees the loop, not the old wave" + l, "sit", s.client.animation());

			// leaving and rejoining the world
			String saved = s.server.save();
			s = new Sim(latency); s.tick = 5; s.server.load(saved); s.tick = 5;
			Sim r = s; s.tick = 1000; s.run(6);
			expect("loop survives a rejoin" + l, "sit", s.client.animation());
			s.server("sitting", "empty"); s.run(6);
			expect("and can still be stopped" + l, "empty", s.client.animation());

			// nothing is rendered for a while, so nothing is known about the loop types
			s = new Sim(latency); s.visible = false;
			s.server("sitting", "sit"); s.run(5); s.server("click", "wave"); s.run(5); s.server("click", "kick"); s.run(5);
			s.visible = true; s.run(30);
			expect("loop requested while out of view" + l, "sit", s.client.animation());
			s = new Sim(latency); s.visible = false;
			s.server("click", "wave"); s.run(5); s.server("dancing", "dance"); s.run(5); s.server("dancing", "empty"); s.run(5);
			s.visible = true; s.run(3);
			expect("play-once from out of view isn't replayed" + l, "empty", s.client.animation());

			// dynamic names stay bounded
			s = new Sim(latency);
			for (int i = 0; i < 500; i++) { s.server("c" + i, "x" + i); s.step(); }
			expect("bounded" + l, true, s.server.save().length() < 1000);
		}

		// what 7.4.x saved
		ProcedureAnimations old = new ProcedureAnimations();
		old.load("undefined"); expect("old idle save", "empty", old.animation());
		old.load("sit"); expect("old save", "sit", old.animation());

		System.out.println(checks + " checks, " + failures + " failed");
		System.exit(failures == 0 ? 0 : 1);
	}
}
