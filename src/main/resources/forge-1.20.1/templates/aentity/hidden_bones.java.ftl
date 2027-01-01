package ${package}.utils;

import java.util.LinkedHashMap;
import java.util.Map;

/**
 * The bones an animated entity hides, kept in one string so they can be synced and saved:
 * "3arm;1head" hides "arm" with everything attached to it, and only the cubes of "head".
 */
public final class HiddenBones {
	public static final int CUBES = 1;
	public static final int CHILDREN = 2;

	private HiddenBones() {
	}

	/** Bone name to what is hidden of it: CUBES, CHILDREN or both added together. */
	public static Map<String, Integer> parse(String hidden) {
		Map<String, Integer> bones = new LinkedHashMap<>();
		for (String entry : hidden.split(";"))
			if (entry.length() > 1 && entry.charAt(0) >= '1' && entry.charAt(0) <= '3')
				bones.put(entry.substring(1), entry.charAt(0) - '0');
		return bones;
	}

	/** Shows or hides bones (names separated by commas) and returns the new string. */
	public static String change(String hidden, String names, boolean visible, boolean children) {
		Map<String, Integer> bones = parse(hidden);
		int parts = children ? CUBES | CHILDREN : CUBES;
		for (String name : names.split("[,;]")) {
			name = name.trim();
			if (name.isEmpty())
				continue;
			int now = bones.getOrDefault(name, 0);
			now = visible ? now & ~parts : now | parts;
			if (now == 0)
				bones.remove(name);
			else
				bones.put(name, now);
		}
		StringBuilder result = new StringBuilder();
		bones.forEach((name, now) -> result.append(result.length() == 0 ? "" : ";").append(now).append(name));
		return result.toString();
	}
}
