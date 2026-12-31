package ${package}.block.renderer;

import net.minecraft.client.Minecraft;
import net.minecraft.client.color.block.BlockTintSource;
import net.minecraft.world.level.block.state.BlockState;

import com.geckolib.renderer.GeoItemRenderer;

import ${package}.block.display.${name}DisplayItem;
import ${package}.block.model.${name}DisplayModel;

public class ${name}DisplayItemRenderer extends GeoItemRenderer<${name}DisplayItem> {
	public ${name}DisplayItemRenderer() {
		super(new ${name}DisplayModel());
	}

	<#if data.tintType != "No tint" && data.isItemTinted>
	<#-- GeckoLib models ignore block tints, so apply the registered block color here -->
	@Override
	public int getRenderColor(${name}DisplayItem animatable, GeoItemRenderer.RenderData renderData, float partialTick) {
		BlockState state = animatable.getBlock().defaultBlockState();
		BlockTintSource tint = Minecraft.getInstance().getBlockColors().getTintSource(state, 0);
		return tint == null ? 0xFFFFFFFF : 0xFF000000 | tint.color(state);
	}
	</#if>
}
