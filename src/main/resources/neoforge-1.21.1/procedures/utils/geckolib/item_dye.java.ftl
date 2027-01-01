/** The color of a dyed item or a dye, -1 for everything else */
private static int getItemDye(ItemStack stack) {
	net.minecraft.world.item.component.DyedItemColor dyed = stack.get(net.minecraft.core.component.DataComponents.DYED_COLOR);
	if (dyed != null)
		return dyed.rgb() & 0xFFFFFF;
	if (stack.getItem() instanceof net.minecraft.world.item.DyeItem item)
		return item.getDyeColor().getTextureDiffuseColor() & 0xFFFFFF;
	return -1;
}

private static String getItemDyeColor(ItemStack stack) {
	int color = getItemDye(stack);
	return color < 0 ? "#FFFFFF" : String.format("#%06X", color);
}
