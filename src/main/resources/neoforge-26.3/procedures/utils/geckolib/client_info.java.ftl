private static boolean isOnClient() {
	return net.neoforged.fml.loading.FMLEnvironment.getDist() == net.neoforged.api.distmarker.Dist.CLIENT;
}

/** A class of its own, so a dedicated server never loads the client classes it uses. The server of a
    singleplayer world gets the same answers as a dedicated one. */
private static class GeckoClientInfo {
	private static boolean isCameraType(String type) {
		net.minecraft.client.Minecraft minecraft = net.minecraft.client.Minecraft.getInstance();
		return minecraft.isSameThread() && minecraft.options.getCameraType().name().equals(type);
	}

	private static boolean isLocalPlayer(Entity entity) {
		return entity != null && entity == net.minecraft.client.Minecraft.getInstance().player;
	}

	private static String getSkinType(Entity entity) {
		if (entity instanceof net.minecraft.client.player.AbstractClientPlayer player)
			return player.getSkin().model() == net.minecraft.world.entity.player.PlayerModelType.SLIM ? "slim" : "default";
		return "null";
	}
}
