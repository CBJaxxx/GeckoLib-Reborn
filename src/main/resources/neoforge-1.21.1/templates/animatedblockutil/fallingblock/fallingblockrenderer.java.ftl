<#-- @formatter:off -->
package ${package}.block.renderer;

import com.mojang.blaze3d.vertex.PoseStack;

import net.minecraft.client.Minecraft;
import net.minecraft.client.renderer.MultiBufferSource;
import net.minecraft.client.renderer.blockentity.BlockEntityRenderer;
import net.minecraft.client.renderer.culling.Frustum;
import net.minecraft.client.renderer.entity.EntityRenderer;
import net.minecraft.client.renderer.entity.EntityRendererProvider;
import net.minecraft.client.renderer.texture.OverlayTexture;
import net.minecraft.client.renderer.texture.TextureAtlas;
import net.minecraft.resources.ResourceLocation;
import net.minecraft.world.level.block.entity.BlockEntity;

import ${package}.block.entity.AnimatedFallingBlockEntity;

<#-- Draws a falling animated block with the block's own block entity renderer (its GeoBlockRenderer) -->
public class AnimatedFallingBlockRenderer extends EntityRenderer<AnimatedFallingBlockEntity> {
	public AnimatedFallingBlockRenderer(EntityRendererProvider.Context context) {
		super(context);
		this.shadowRadius = 0.5f;
	}

	@Override
	public boolean shouldRender(AnimatedFallingBlockEntity entity, Frustum culler, double camX, double camY, double camZ) {
		return super.shouldRender(entity, culler, camX, camY, camZ) && entity.getBlockState() != entity.level().getBlockState(entity.blockPosition());
	}

	@Override
	public void render(AnimatedFallingBlockEntity entity, float entityYaw, float partialTick, PoseStack poseStack, MultiBufferSource bufferSource, int packedLight) {
		BlockEntity blockEntity = entity.getRenderBlockEntity();
		if (blockEntity != null) {
			BlockEntityRenderer<BlockEntity> renderer = Minecraft.getInstance().getBlockEntityRenderDispatcher().getRenderer(blockEntity);
			if (renderer != null) {
				poseStack.pushPose();
				poseStack.translate(-0.5, 0.0, -0.5);
				<#-- The detached block entity sits at the start position, so light it where the entity is now -->
				renderer.render(blockEntity, partialTick, poseStack, bufferSource, packedLight, OverlayTexture.NO_OVERLAY);
				poseStack.popPose();
			}
		}
		super.render(entity, entityYaw, partialTick, poseStack, bufferSource, packedLight);
	}

	@Override
	public ResourceLocation getTextureLocation(AnimatedFallingBlockEntity entity) {
		return TextureAtlas.LOCATION_BLOCKS;
	}
}
<#-- @formatter:on -->
