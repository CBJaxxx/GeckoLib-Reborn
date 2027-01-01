/** The color of a dyed item or a dye, -1 for everything else */
private static int getItemDye(ItemStack stack) {
	if (stack.getItem() instanceof net.minecraft.world.item.DyeableLeatherItem item && item.hasCustomColor(stack))
		return item.getColor(stack) & 0xFFFFFF;
	if (stack.getItem() instanceof net.minecraft.world.item.DyeItem item) {
		float[] color = item.getDyeColor().getTextureDiffuseColors();
		return Math.round(color[0] * 255f) << 16 | Math.round(color[1] * 255f) << 8 | Math.round(color[2] * 255f);
	}
	return -1;
}

private static String getItemDyeColor(ItemStack stack) {
	int color = getItemDye(stack);
	return color < 0 ? "#FFFFFF" : String.format("#%06X", color);
}
