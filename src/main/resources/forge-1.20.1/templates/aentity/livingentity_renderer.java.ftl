<#--
 # MCreator (https://mcreator.net/)
 # Copyright (C) 2012-2020, Pylo
 # Copyright (C) 2020-2022, Pylo, opensource contributors
 #
 # This program is free software: you can redistribute it and/or modify
 # it under the terms of the GNU General Public License as published by
 # the Free Software Foundation, either version 3 of the License, or
 # (at your option) any later version.
 #
 # This program is distributed in the hope that it will be useful,
 # but WITHOUT ANY WARRANTY; without even the implied warranty of
 # MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 # GNU General Public License for more details.
 #
 # You should have received a copy of the GNU General Public License
 # along with this program.  If not, see <https://www.gnu.org/licenses/>.
 #
 # Additional permission for code generator templates (*.ftl files)
 #
 # As a special exception, you may create a larger work that contains part or
 # all of the MCreator code generator templates (*.ftl files) and distribute
 # that work under terms of your choice, so long as that work isn't itself a
 # template for code generation. Alternatively, if you modify or redistribute
 # the template itself, you may (at your option) remove this special exception,
 # which will cause the template and the resulting code generator output files
 # to be licensed under the GNU General Public License without this special
 # exception.
-->

<#-- @formatter:off -->

<#include "../procedures.java.ftl">

package ${package}.client.renderer;

import software.bernie.geckolib.renderer.GeoRenderer;
import software.bernie.geckolib.renderer.layer.BlockAndItemGeoLayer;
import software.bernie.geckolib.cache.object.GeoBone;
import ${package}.utils.HiddenBones;
import net.minecraft.client.renderer.texture.OverlayTexture;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.HumanoidArm;
import net.minecraft.world.item.ItemDisplayContext;
import net.minecraft.world.item.ItemStack;
import net.minecraft.world.item.ShieldItem;
import net.minecraft.client.Minecraft;
import com.mojang.math.Axis;
import java.util.ArrayList;
import java.util.List;

<#assign shadowRadius = "this.shadowRadius = " + data.modelShadowSize + "f;">

<#assign heldItems = data.rightHandBone?has_content || data.leftHandBone?has_content>
<#assign scaleHeldItems = heldItems && data.heldItemScale?? && (hasProcedure(data.heldItemScale) || data.heldItemScale.getFixedValue() != 1)>

public class ${name}Renderer extends GeoEntityRenderer<${name}Entity> {
  public ${name}Renderer(EntityRendererProvider.Context renderManager) {
     super(renderManager, new ${name}Model());
     ${shadowRadius}
     <#if data.mobModelGlowTexture?has_content && data.mobModelGlowTexture != data.mobModelTexture>
     addRenderLayer(new ${name}Layer(this));
     </#if>
     <#if heldItems>
     addRenderLayer(new HeldItemLayer(this));
     </#if>
  }

   @Override
   public RenderType getRenderType(${name}Entity animatable, ResourceLocation texture, MultiBufferSource bufferSource, float partialTick) {
		return RenderType.entityTranslucent(getTextureLocation(animatable));
	}

	@Override
	public void preRender(PoseStack poseStack, ${name}Entity entity, BakedGeoModel model, MultiBufferSource bufferSource, VertexConsumer buffer, boolean isReRender, float partialTick, int packedLight, int packedOverlay, float red, float green,
			float blue, float alpha) {
			if (!isReRender)
				hideBones(model, entity.getEntityData().get(${name}Entity.HIDDEN_BONES));
			<#if data.visualScale??>
			<#if hasProcedure(data.visualScale)>
        		Level world = entity.level();
        		double x = entity.getX();
        		double y = entity.getY();
        		double z = entity.getZ();
        		float scale = (float) <@procedureOBJToNumberCode data.visualScale/>;

        	<#else>
        		float scale = ${data.visualScale.getFixedValue()}f;
        	</#if>
                this.scaleHeight = scale;
                this.scaleWidth = scale;
            </#if>
                super.preRender(poseStack, entity, model, bufferSource, buffer, isReRender, partialTick, packedLight, packedOverlay, red, green, blue, alpha);
	}

<#if data.disableDeathRotation>
 @Override
	protected float getDeathMaxRotation(${name}Entity entityLivingBaseIn) {
		return 0.0F;
	} 
</#if>

	<#-- Baked models are shared by all entities that use them, so what one entity hides
	     has to be put back as soon as it is drawn. -->
	private final List<Runnable> bonesToRestore = new ArrayList<>();

	private void hideBones(BakedGeoModel model, String hiddenBones) {
		restoreBones();
		HiddenBones.parse(hiddenBones).forEach((name, parts) -> model.getBone(name).ifPresent(bone -> {
			boolean hidden = bone.isHidden();
			boolean childrenHidden = bone.isHidingChildren();
			bonesToRestore.add(() -> {
				bone.setHidden(hidden);
				bone.setChildrenHidden(childrenHidden);
			});
			bone.setHidden(hidden || (parts & HiddenBones.CUBES) != 0);
			bone.setChildrenHidden(childrenHidden || (parts & HiddenBones.CHILDREN) != 0);
		}));
	}

	private void restoreBones() {
		bonesToRestore.forEach(Runnable::run);
		bonesToRestore.clear();
	}

	@Override
	public void doPostRenderCleanup() {
		super.doPostRenderCleanup();
		restoreBones();
	}
	<#if scaleHeldItems>

	private static float heldItemScale(${name}Entity entity) {
		<#if hasProcedure(data.heldItemScale)>
		Level world = entity.level();
		double x = entity.getX();
		double y = entity.getY();
		double z = entity.getZ();
		return (float) <@procedureOBJToNumberCode data.heldItemScale/>;
		<#else>
		return ${data.heldItemScale.getFixedValue()}f;
		</#if>
	}
	</#if>
	<#if heldItems>

	/** Draws the main hand and off hand items on the chosen bones. */
	private static class HeldItemLayer extends BlockAndItemGeoLayer<${name}Entity> {
		private HeldItemLayer(GeoRenderer<${name}Entity> renderer) {
			super(renderer);
		}

		private static HumanoidArm armOf(GeoBone bone) {
			<#if data.rightHandBone?has_content>
			if (bone.getName().equals("${data.rightHandBone}"))
				return HumanoidArm.RIGHT;
			</#if>
			<#if data.leftHandBone?has_content>
			if (bone.getName().equals("${data.leftHandBone}"))
				return HumanoidArm.LEFT;
			</#if>
			return null;
		}

		@Override
		protected ItemStack getStackForBone(GeoBone bone, ${name}Entity animatable) {
			HumanoidArm arm = armOf(bone);
			if (arm == null || bone.isHidden())
				return null;
			ItemStack stack = arm == animatable.getMainArm() ? animatable.getMainHandItem() : animatable.getOffhandItem();
			return stack.isEmpty() ? null : stack;
		}

		@Override
		protected void renderStackForBone(PoseStack poseStack, GeoBone bone, ItemStack stack, ${name}Entity animatable, MultiBufferSource bufferSource, float partialTick, int packedLight, int packedOverlay) {
			boolean left = armOf(bone) == HumanoidArm.LEFT;
			poseStack.pushPose();
			<#if scaleHeldItems>
			float scale = heldItemScale(animatable);
			poseStack.scale(scale, scale, scale);
			</#if>
			poseStack.mulPose(Axis.XP.rotationDegrees(-90f));
			poseStack.translate(0, 0.125f, -0.0625f);
			if (stack.getItem() instanceof ShieldItem) {
				poseStack.translate(0, 0.125f, left ? 0.25f : -0.25f);
				if (left)
					poseStack.mulPose(Axis.YP.rotationDegrees(180f));
			}
			Minecraft.getInstance().getItemRenderer().renderStatic(animatable, stack, left ? ItemDisplayContext.THIRD_PERSON_LEFT_HAND : ItemDisplayContext.THIRD_PERSON_RIGHT_HAND, left,
					poseStack, bufferSource, animatable.level(), packedLight, OverlayTexture.NO_OVERLAY, animatable.getId());
			poseStack.popPose();
		}
	}
	</#if>
}