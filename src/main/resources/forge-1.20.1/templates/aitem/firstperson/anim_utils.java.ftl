package ${package}.utils;

public class AnimUtils {
	public static void renderPartOverBone(ModelPart model, GeoBone bone, PoseStack stack, VertexConsumer buffer, int packedLightIn,
			int packedOverlayIn, float alpha) {
		renderPartOverBone(model, bone, stack, buffer, packedLightIn, packedOverlayIn, 1.0f, 1.0f, 1.0f, alpha);
	}

	public static void renderPartOverBone(ModelPart model, GeoBone bone, PoseStack stack, VertexConsumer buffer, int packedLightIn,
			int packedOverlayIn, float r, float g, float b, float a) {
		setupModelFromBone(model, bone);
		model.render(stack, buffer, packedLightIn, packedOverlayIn, r, g, b, a);
	}

	public static void setupModelFromBone(ModelPart model, GeoBone bone) {
		model.setPos(bone.getPivotX(), bone.getPivotY(), bone.getPivotZ());
		model.xRot = 0.0f;
		model.yRot = 0.0f;
		model.zRot = 0.0f;
	}

	/**
	 * Moves the player arm along with the hand when the model animates it in a group nested in
	 * the arm's group, instead of the arm's group itself. Only the animation is applied: how the
	 * nested group is rotated at rest is part of the hand that the player arm replaces.
	 */
	public static void followNestedBones(PoseStack stack, GeoBone armBone) {
		java.util.ArrayDeque<GeoBone> nested = new java.util.ArrayDeque<>();
		for (GeoBone bone = nestedHand(armBone); bone != null; bone = nestedHand(bone)) {
			software.bernie.geckolib.util.RenderUtils.prepMatrixForBone(stack, bone);
			nested.push(bone);
		}
		for (GeoBone bone : nested) {
			software.bernie.geckolib.core.state.BoneSnapshot rest = bone.getInitialSnapshot();
			if (rest == null)
				continue;
			stack.translate(bone.getPivotX() / 16f, bone.getPivotY() / 16f, bone.getPivotZ() / 16f);
			stack.mulPose(com.mojang.math.Axis.XP.rotation(-rest.getRotX()));
			stack.mulPose(com.mojang.math.Axis.YP.rotation(-rest.getRotY()));
			stack.mulPose(com.mojang.math.Axis.ZP.rotation(-rest.getRotZ()));
			stack.translate(-bone.getPivotX() / 16f, -bone.getPivotY() / 16f, -bone.getPivotZ() / 16f);
		}
	}

	/** The nested group that holds the hand's cubes, or null if the given group has cubes itself. */
	private static GeoBone nestedHand(GeoBone bone) {
		if (!bone.getCubes().isEmpty())
			return null;
		for (GeoBone child : bone.getChildBones()) {
			if (!child.getCubes().isEmpty() || nestedHand(child) != null)
				return child;
		}
		return null;
	}

}
