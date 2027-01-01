private static Entity findNearbyEntityFromUUID(LevelAccessor world, String uuid, double radius, double x, double y, double z) {
	for (Entity found : world.getEntitiesOfClass(Entity.class, new AABB(x - radius, y - radius, z - radius, x + radius, y + radius, z + radius), e -> true)) {
		if (found.getStringUUID().equalsIgnoreCase(uuid) && found.distanceToSqr(x, y, z) <= radius * radius)
			return found;
	}
	return null;
}
