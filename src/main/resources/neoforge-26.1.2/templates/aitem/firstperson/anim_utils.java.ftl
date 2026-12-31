package ${package}.utils;

import com.geckolib.cache.model.GeoBone;
import com.geckolib.cache.model.cuboid.CuboidGeoBone;
import com.geckolib.util.RenderUtil;

import com.mojang.blaze3d.vertex.PoseStack;
import com.mojang.math.Axis;

import net.minecraft.client.model.geom.ModelPart;
import net.minecraft.client.renderer.SubmitNodeCollector;
import net.minecraft.client.renderer.rendertype.RenderTypes;
import net.minecraft.client.renderer.texture.OverlayTexture;
import net.minecraft.resources.Identifier;

import java.util.ArrayList;
import java.util.List;

public class AnimUtils {

	public static void setupModelFromBone(ModelPart model, GeoBone bone) {
		model.resetPose();
		model.setPos(bone.pivotX(), bone.pivotY(), bone.pivotZ());
		model.xRot = 0.0f;
		model.yRot = 0.0f;
		model.zRot = 0.0f;
		model.visible = true;
	}

	public static void submitPartOverBone(ModelPart model, GeoBone bone, PoseStack poseStack,
			SubmitNodeCollector renderTasks, Identifier texture, int packedLight) {
		setupModelFromBone(model, bone);
		renderTasks.submitModelPart(model, poseStack, RenderTypes.entityTranslucent(texture), packedLight,
				OverlayTexture.NO_OVERLAY, null);
	}

	/**
	 * The groups to follow from the arm's group down to the hand's cubes, when the model has the
	 * hand in a group nested in the arm's group. Empty if the arm's group has cubes itself.
	 */
	public static List<GeoBone> nestedHandBones(GeoBone armBone) {
		List<GeoBone> nested = new ArrayList<>();
		for (GeoBone bone = nestedHand(armBone); bone != null; bone = nestedHand(bone))
			nested.add(bone);
		return nested;
	}

	private static GeoBone nestedHand(GeoBone bone) {
		if (hasCubes(bone))
			return null;
		for (GeoBone child : bone.children()) {
			if (hasCubes(child) || nestedHand(child) != null)
				return child;
		}
		return null;
	}

	private static boolean hasCubes(GeoBone bone) {
		return bone instanceof CuboidGeoBone cuboid && cuboid.cubes.length > 0;
	}

	/**
	 * Moves the player arm along with the hand when the model animates it in a nested group. Only
	 * the animation is applied: how the nested group is rotated at rest is part of the hand that
	 * the player arm replaces.
	 */
	public static void followNestedBones(PoseStack poseStack, GeoBone armBone) {
		List<GeoBone> nested = nestedHandBones(armBone);
		for (GeoBone bone : nested)
			RenderUtil.prepMatrixForBone(poseStack, bone);
		for (int i = nested.size() - 1; i >= 0; i--) {
			GeoBone bone = nested.get(i);
			bone.translateToPivotPoint(poseStack);
			poseStack.mulPose(Axis.XP.rotation(-bone.baseRotX()));
			poseStack.mulPose(Axis.YP.rotation(-bone.baseRotY()));
			poseStack.mulPose(Axis.ZP.rotation(-bone.baseRotZ()));
			bone.translateAwayFromPivotPoint(poseStack);
		}
	}

}
