<#-- @formatter:off -->
package ${package}.client.renderer.item;

import net.neoforged.api.distmarker.Dist;
import net.neoforged.bus.api.SubscribeEvent;
import net.neoforged.fml.common.EventBusSubscriber;
import net.neoforged.neoforge.client.extensions.common.IClientItemExtensions;
import net.neoforged.neoforge.client.extensions.common.RegisterClientExtensionsEvent;

import net.minecraft.client.Minecraft;
import net.minecraft.client.model.HumanoidModel;
import net.minecraft.client.player.LocalPlayer;
import net.minecraft.world.entity.HumanoidArm;
import net.minecraft.world.entity.LivingEntity;
import net.minecraft.world.InteractionHand;
import net.minecraft.world.item.ItemStack;

import com.mojang.blaze3d.vertex.PoseStack;

import ${package}.init.${JavaModName}Items;
import ${package}.item.${name}Item;

@EventBusSubscriber(Dist.CLIENT)
public class ${name}ItemClient {

	@SubscribeEvent
	public static void registerItemExtensions(RegisterClientExtensionsEvent event) {
		event.registerItem(new IClientItemExtensions() {
			<#if data.enableArmPose>
			@Override
			public HumanoidModel.ArmPose getArmPose(LivingEntity entityLiving, InteractionHand hand, ItemStack itemStack) {
				<#-- itemStack is already the stack held in `hand` (the game calls this once
				     per hand with that hand's own stack), so the pose should apply whenever
				     this item is simply being held there. Gating on getUsedItemHand() limited
				     it to the brief window an item is actively being "used" (e.g. right-click
				     held), which is empty for items with no use action - the pose never showed. -->
				if (!itemStack.isEmpty()) {
					return (HumanoidModel.ArmPose) ${name}Item.ArmPoseHolder.ARM_POSE.getValue();
				}
				return HumanoidModel.ArmPose.EMPTY;
			}
			</#if>

			<#if data.disableSwing>
			@Override
			public boolean applyForgeHandTransform(PoseStack poseStack, PlayerRenderState playerRenderState, HumanoidArm arm, ItemStack itemInHand, float partialTick, float equipProcess, float swingProcess) {
				int i = arm == HumanoidArm.RIGHT ? 1 : -1;
				poseStack.translate(i * 0.56F, -0.52F, -0.72F);
				LocalPlayer player = Minecraft.getInstance().player;
				if (player != null && player.getUseItem() == itemInHand) {
					poseStack.translate(0.05, 0.05, 0.05);
				}
				return true;
			}
			</#if>
		}, ${JavaModName}Items.${data.getModElement().getRegistryNameUpper()}.get());
	}
}
<#-- @formatter:on -->
