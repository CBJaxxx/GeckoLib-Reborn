<#-- @formatter:off -->
package ${package}.block.renderer;

import com.mojang.blaze3d.vertex.PoseStack;

import net.minecraft.client.Minecraft;
import net.minecraft.client.renderer.SubmitNodeCollector;
import net.minecraft.client.renderer.blockentity.BlockEntityRenderer;
import net.minecraft.client.renderer.blockentity.state.BlockEntityRenderState;
import net.minecraft.client.renderer.culling.Frustum;
import net.minecraft.client.renderer.entity.EntityRenderer;
import net.minecraft.client.renderer.entity.EntityRendererProvider;
import net.minecraft.client.renderer.entity.state.EntityRenderState;
import net.minecraft.client.renderer.state.level.CameraRenderState;
import net.minecraft.world.level.block.entity.BlockEntity;

import ${package}.block.entity.AnimatedFallingBlockEntity;

import javax.annotation.Nullable;

<#-- Draws a falling animated block with the block's own block entity renderer (its GeoBlockRenderer) -->
public class AnimatedFallingBlockRenderer extends EntityRenderer<AnimatedFallingBlockEntity, AnimatedFallingBlockRenderer.State> {
	public AnimatedFallingBlockRenderer(EntityRendererProvider.Context context) {
		super(context);
		this.shadowRadius = 0.5f;
	}

	@Override
	public boolean shouldRender(AnimatedFallingBlockEntity entity, Frustum culler, double camX, double camY, double camZ, float partialTicks) {
		return super.shouldRender(entity, culler, camX, camY, camZ, partialTicks) && entity.getBlockState() != entity.level().getBlockState(entity.blockPosition());
	}

	@Override
	public State createRenderState() {
		return new State();
	}

	@Override
	public void extractRenderState(AnimatedFallingBlockEntity entity, State state, float partialTicks) {
		super.extractRenderState(entity, state, partialTicks);
		state.blockEntityState = null;
		BlockEntity blockEntity = entity.getRenderBlockEntity();
		if (blockEntity == null)
			return;
		BlockEntityRenderer<BlockEntity, BlockEntityRenderState> renderer = Minecraft.getInstance().getBlockEntityRenderDispatcher().getRenderer(blockEntity);
		if (renderer == null)
			return;
		BlockEntityRenderState blockEntityState = renderer.createRenderState();
		renderer.extractRenderState(blockEntity, blockEntityState, partialTicks, entity.position(), null);
		<#-- The detached block entity sits at the start position, so light it where the entity is now -->
		blockEntityState.lightCoords = state.lightCoords;
		state.blockEntityState = blockEntityState;
	}

	@Override
	public void submit(State state, PoseStack poseStack, SubmitNodeCollector submitNodeCollector, CameraRenderState camera) {
		if (state.blockEntityState != null) {
			poseStack.pushPose();
			poseStack.translate(-0.5, 0.0, -0.5);
			Minecraft.getInstance().getBlockEntityRenderDispatcher().submit(state.blockEntityState, poseStack, submitNodeCollector, camera);
			poseStack.popPose();
		}
		super.submit(state, poseStack, submitNodeCollector, camera);
	}

	public static class State extends EntityRenderState {
		@Nullable
		public BlockEntityRenderState blockEntityState;
	}
}
<#-- @formatter:on -->
