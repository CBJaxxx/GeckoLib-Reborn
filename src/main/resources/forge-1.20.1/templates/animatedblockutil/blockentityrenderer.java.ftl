package ${package}.block.renderer;

public class ${name}TileRenderer extends GeoBlockRenderer<${name}TileEntity> {
	public ${name}TileRenderer() {
		super(new ${name}BlockModel());
	}

	@Override
	public RenderType getRenderType(${name}TileEntity animatable, ResourceLocation texture, MultiBufferSource bufferSource, float partialTick) {
		return RenderType.entityTranslucent(getTextureLocation(animatable));
	}

	<#if data.tintType != "No tint">
	<#-- GeckoLib models ignore block tints, so apply the registered block color here -->
	@Override
	public software.bernie.geckolib.core.object.Color getRenderColor(${name}TileEntity animatable, float partialTick, int packedLight) {
		return software.bernie.geckolib.core.object.Color.ofOpaque(Minecraft.getInstance().getBlockColors().getColor(animatable.getBlockState(), animatable.getLevel(), animatable.getBlockPos(), 0));
	}
	</#if>
}
