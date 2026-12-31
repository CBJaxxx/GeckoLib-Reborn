package ${package}.block.renderer;

import net.minecraft.client.Minecraft;
import net.minecraft.client.color.block.BlockTintSource;
import net.minecraft.client.multiplayer.ClientLevel;

import com.geckolib.renderer.GeoBlockRenderer;

import net.minecraft.client.renderer.blockentity.BlockEntityRendererProvider;
import net.minecraft.client.renderer.blockentity.state.BlockEntityRenderState;

import javax.annotation.Nullable;

import ${package}.block.entity.${name}TileEntity;
import ${package}.block.model.${name}BlockModel;

public class ${name}TileRenderer extends GeoBlockRenderer<${name}TileEntity, BlockEntityRenderState> {
	public ${name}TileRenderer(BlockEntityRendererProvider.Context context) {
		super(context, new ${name}BlockModel());
	}

	<#if data.tintType != "No tint">
	<#-- GeckoLib models ignore block tints, so apply the registered block color here -->
	@Override
	public int getRenderColor(${name}TileEntity animatable, @Nullable Void relatedObject, float partialTick) {
		BlockTintSource tint = Minecraft.getInstance().getBlockColors().getTintSource(animatable.getBlockState(), 0);
		if (tint == null)
			return 0xFFFFFFFF;
		return 0xFF000000 | (animatable.getLevel() instanceof ClientLevel level
				? tint.colorInWorld(animatable.getBlockState(), level, animatable.getBlockPos())
				: tint.color(animatable.getBlockState()));
	}
	</#if>
}
