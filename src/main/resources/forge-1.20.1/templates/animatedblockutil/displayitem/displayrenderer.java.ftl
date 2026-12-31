package ${package}.block.renderer;

public class ${name}DisplayItemRenderer extends GeoItemRenderer<${name}DisplayItem> {
    public ${name}DisplayItemRenderer() {
        super(new ${name}DisplayModel());
    }

	@Override
	public RenderType getRenderType(${name}DisplayItem animatable, ResourceLocation texture, MultiBufferSource bufferSource, float partialTick) {
		return RenderType.entityTranslucent(getTextureLocation(animatable));
	}

	<#if data.tintType != "No tint" && data.isItemTinted>
	<#-- GeckoLib models ignore block tints, so apply the registered block color here -->
	@Override
	public software.bernie.geckolib.core.object.Color getRenderColor(${name}DisplayItem animatable, float partialTick, int packedLight) {
		return software.bernie.geckolib.core.object.Color.ofOpaque(Minecraft.getInstance().getBlockColors().getColor(animatable.getBlock().defaultBlockState(), null, null, 0));
	}
	</#if>
}
