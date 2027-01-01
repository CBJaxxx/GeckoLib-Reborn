<#-- @formatter:off -->
<#include "../procedures.java.ftl">

package ${package}.client.renderer;

import com.geckolib.constant.DefaultAnimations;
import com.geckolib.constant.dataticket.DataTicket;
import com.geckolib.renderer.GeoEntityRenderer;
import com.geckolib.renderer.base.BoneSnapshots;
import com.geckolib.renderer.base.GeoRenderState;
import com.geckolib.renderer.base.RenderPassInfo;
import com.geckolib.renderer.base.PerBoneRender;
import com.geckolib.renderer.layer.builtin.BlockAndItemGeoLayer;
import com.geckolib.renderer.layer.builtin.ItemInHandGeoLayer;
import com.geckolib.cache.model.GeoBone;
import com.geckolib.util.RenderUtil;

import ${package}.${JavaModName};
import ${package}.utils.HiddenBones;
import com.mojang.blaze3d.vertex.PoseStack;
import net.minecraft.client.renderer.SubmitNodeCollector;
import net.minecraft.client.renderer.item.ItemStackRenderState;
import net.minecraft.world.entity.Entity;
import net.minecraft.world.entity.HumanoidArm;
import net.minecraft.world.item.ItemDisplayContext;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.BiConsumer;

import net.minecraft.client.renderer.entity.EntityRendererProvider;
import net.minecraft.client.renderer.entity.state.LivingEntityRenderState;
import net.minecraft.client.renderer.rendertype.RenderType;
import net.minecraft.client.renderer.rendertype.RenderTypes;
import net.minecraft.resources.Identifier;
import net.minecraft.world.level.Level;

import ${package}.entity.${name}Entity;
import ${package}.entity.model.${name}Model;
<#if data.mobModelGlowTexture?has_content && data.mobModelGlowTexture != data.mobModelTexture>
import ${package}.entity.layer.${name}Layer;
</#if>

<#assign heldItems = data.rightHandBone?has_content || data.leftHandBone?has_content>
<#assign scaleHeldItems = heldItems && data.heldItemScale?? && (hasProcedure(data.heldItemScale) || data.heldItemScale.getFixedValue() != 1)>

public class ${name}Renderer extends GeoEntityRenderer<${name}Entity, LivingEntityRenderState> {
	public static final DataTicket<Float> VISUAL_SCALE = DataTicket.create("${modid}_${registryname}_visual_scale", Float.class);
	public static final DataTicket<String> HIDDEN_BONES = DataTicket.create("${modid}_${registryname}_hidden_bones", String.class);
	<#if data.headMovement && hasProcedure(data.headMovementCondition)>
	public static final DataTicket<Boolean> HEAD_MOVEMENT = DataTicket.create("${modid}_${registryname}_head_movement", Boolean.class);
	</#if>
	<#if scaleHeldItems>
	public static final DataTicket<Float> HELD_ITEM_SCALE = DataTicket.create("${modid}_${registryname}_held_item_scale", Float.class);
	</#if>

	public ${name}Renderer(EntityRendererProvider.Context context) {
		super(context, new ${name}Model());
		this.shadowRadius = ${data.modelShadowSize}f;
		<#if data.mobModelGlowTexture?has_content && data.mobModelGlowTexture != data.mobModelTexture>
		this.withRenderLayer(new ${name}Layer(this));
		</#if>
		<#if heldItems>
		this.withRenderLayer(new HeldItemLayer(context, this));
		</#if>
	}

	@Override
	public RenderType getRenderType(LivingEntityRenderState renderState, Identifier texture) {
		if (!renderState.isInvisible)
			return RenderTypes.entityTranslucent(texture);
		return super.getRenderType(renderState, texture);
	}

	@Override
    public void adjustModelBonesForRender(RenderPassInfo<LivingEntityRenderState> renderPassInfo, BoneSnapshots snapshots) {
        // Hide Blockbench utility bones (same as before)
        snapshots.ifPresent("hitbox", snapshot -> snapshot.skipRender(true).skipChildrenRender(true));
        snapshots.ifPresent("tag_name", snapshot -> snapshot.skipRender(true).skipChildrenRender(true));

        HiddenBones.parse(renderPassInfo.renderState().getOrDefaultGeckolibData(HIDDEN_BONES, "")).forEach((name, parts) -> snapshots.ifPresent(name, snapshot -> {
            if ((parts & HiddenBones.CUBES) != 0)
                snapshot.skipRender(true);
            if ((parts & HiddenBones.CHILDREN) != 0)
                snapshot.skipChildrenRender(true);
        }));

        // The head rotation is now done with this render helper to target the bone
        <#if data.headMovement>
        <#if hasProcedure(data.headMovementCondition)>
        if (renderPassInfo.renderState().getOrDefaultGeckolibData(HEAD_MOVEMENT, true))
        </#if>
        DefaultAnimations.hardcodedHeadRotation(renderPassInfo, snapshots, "${data.groupName}");
        </#if>
    }

	<#assign needsScale = data.visualScale?? && (hasProcedure(data.visualScale) || data.visualScale.getFixedValue() != 1)>
	@Override
	public void addRenderData(${name}Entity animatable, Void relatedObject, LivingEntityRenderState renderState, float partialTick) {
		renderState.addGeckolibData(HIDDEN_BONES, animatable.getEntityData().get(${name}Entity.HIDDEN_BONES));
		<#if data.headMovement && hasProcedure(data.headMovementCondition)>
		renderState.addGeckolibData(HEAD_MOVEMENT, headMovement(animatable));
		</#if>
		<#if needsScale>
		<#if hasProcedure(data.visualScale)>
		Entity entity = animatable;
		Level world = animatable.level();
		double x = animatable.getX();
		double y = animatable.getY();
		double z = animatable.getZ();
		float scale = (float) <@procedureOBJToNumberCode data.visualScale/>;
		<#else>
		float scale = ${data.visualScale.getFixedValue()}f;
		</#if>
		renderState.addGeckolibData(VISUAL_SCALE, scale);
		</#if>
	}

	<#if data.headMovement && hasProcedure(data.headMovementCondition)>
	private static boolean headMovement(${name}Entity entity) {
		Level world = entity.level();
		double x = entity.getX();
		double y = entity.getY();
		double z = entity.getZ();
		return <@procedureOBJToConditionCode data.headMovementCondition/>;
	}
	</#if>

	<#if needsScale>
	@Override
	public void scaleModelForRender(RenderPassInfo<LivingEntityRenderState> renderPassInfo, float widthScale, float heightScale) {
		float scale = renderPassInfo.renderState().getOrDefaultGeckolibData(VISUAL_SCALE, 1f);
		super.scaleModelForRender(renderPassInfo, widthScale * scale, heightScale * scale);
	}
	</#if>

	<#if data.disableDeathRotation>
	@Override
	protected float getDeathMaxRotation(GeoRenderState renderState) {
		return 0.0F;
	}
	</#if>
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
	private static class HeldItemLayer extends ItemInHandGeoLayer<${name}Entity, Void, LivingEntityRenderState> {
		private static final Set<String> MISSING_BONES = new HashSet<>();

		private HeldItemLayer(EntityRendererProvider.Context context, ${name}Renderer renderer) {
			super(context, renderer, <#if data.rightHandBone?has_content>"${data.rightHandBone}"<#else>null</#if>, <#if data.leftHandBone?has_content>"${data.leftHandBone}"<#else>null</#if>);
		}

		@Override
		protected RenderData renderDataForHand(String boneName, HumanoidArm arm, ${name}Entity animatable, LivingEntityRenderState renderState) {
			RenderData data = super.renderDataForHand(boneName, arm, animatable, renderState);
			<#-- GeckoLib 5.5.2 uses the first person pose for the off hand of left-handed mobs -->
			if (data.displayContext() != ItemDisplayContext.FIRST_PERSON_RIGHT_HAND)
				return data;
			ItemDisplayContext context = ItemDisplayContext.THIRD_PERSON_RIGHT_HAND;
			return RenderData.item(boneName, context, RenderUtil.createRenderStateForItem(animatable.getOffhandItem(), this.itemModelResolver, context, animatable));
		}

		<#if scaleHeldItems>
		@Override
		public void addRenderData(${name}Entity animatable, Void relatedObject, LivingEntityRenderState renderState, float partialTick) {
			super.addRenderData(animatable, relatedObject, renderState, partialTick);
			renderState.addGeckolibData(HELD_ITEM_SCALE, heldItemScale(animatable));
		}
		</#if>

		<#-- Leaves out items on hidden bones, and on bones the model does not have: GeckoLib
		     would write an error to the log for those on every frame. -->
		@Override
		public void addPerBoneRender(RenderPassInfo<LivingEntityRenderState> renderPassInfo, BiConsumer<GeoBone, PerBoneRender<LivingEntityRenderState>> consumer) {
			Map<String, Integer> hidden = HiddenBones.parse(renderPassInfo.renderState().getOrDefaultGeckolibData(HIDDEN_BONES, ""));
			List<RenderData> shown = new ArrayList<>();
			for (RenderData item : renderPassInfo.renderState().getOrDefaultGeckolibData(BlockAndItemGeoLayer.CONTENTS, List.<RenderData>of())) {
				GeoBone bone = renderPassInfo.model().getBone(item.boneName()).orElse(null);
				if (bone == null) {
					if (MISSING_BONES.add(item.boneName()))
						${JavaModName}.LOGGER.warn("The model of ${name} has no bone \"{}\" to draw the held item on", item.boneName());
				} else if (!isHidden(bone, hidden)) {
					shown.add(item);
				}
			}
			renderPassInfo.renderState().addGeckolibData(BlockAndItemGeoLayer.CONTENTS, shown);
			super.addPerBoneRender(renderPassInfo, consumer);
		}

		private static boolean isHidden(GeoBone bone, Map<String, Integer> hidden) {
			if ((hidden.getOrDefault(bone.name(), 0) & HiddenBones.CUBES) != 0)
				return true;
			for (GeoBone parent = bone.parent(); parent != null; parent = parent.parent())
				if ((hidden.getOrDefault(parent.name(), 0) & HiddenBones.CHILDREN) != 0)
					return true;
			return false;
		}
		<#if scaleHeldItems>

		@Override
		protected void submitItemStackRender(PoseStack poseStack, GeoBone bone, ItemStackRenderState stackState, ItemDisplayContext displayContext, LivingEntityRenderState renderState, SubmitNodeCollector renderTasks, int packedLight) {
			float scale = renderState.getOrDefaultGeckolibData(HELD_ITEM_SCALE, 1f);
			poseStack.pushPose();
			poseStack.scale(scale, scale, scale);
			super.submitItemStackRender(poseStack, bone, stackState, displayContext, renderState, renderTasks, packedLight);
			poseStack.popPose();
		}
		</#if>
	}
	</#if>
}
<#-- @formatter:on -->
