<#-- @formatter:off -->
<#include "../mcitems.ftl">
<#include "../procedures.java.ftl">

package ${package}.item;

import java.util.HashMap;
import java.util.Map;
import java.util.Set;
import java.util.function.Consumer;

import javax.annotation.Nullable;

import com.geckolib.animatable.GeoItem;
import com.geckolib.animatable.client.GeoRenderProvider;
import com.geckolib.animatable.instance.AnimatableInstanceCache;
import com.geckolib.animatable.manager.AnimatableManager;
import com.geckolib.animation.AnimationController;
import com.geckolib.animation.RawAnimation;
import com.geckolib.animation.object.LoopType;
import com.geckolib.animation.object.PlayState;
import com.geckolib.animation.state.AnimationPoint;
import com.geckolib.animation.state.AnimationTest;
import com.geckolib.renderer.GeoArmorRenderer;
import com.geckolib.util.GeckoLibUtil;

import it.unimi.dsi.fastutil.objects.ObjectArrayList;
import it.unimi.dsi.fastutil.objects.ObjectOpenHashSet;

import ${package}.client.renderer.${name}ArmorRenderer;

public abstract class ${name}Item extends Item implements GeoItem {
	private final AnimatableInstanceCache cache = GeckoLibUtil.createInstanceCache(this);

	<#-- Per-stack, keyed by GeoItem's own per-ItemStack id - NOT a plain instance field.
	     Items are singletons (one Java object per armor slot type, shared by every wearer),
	     so a plain field here would let one player's animation trigger bleed into every
	     other stack of the same armor piece. The requested animation itself lives directly
	     on the ItemStack's own CustomData ("geckoAnim"), so it needs no such map. -->
	private final Map<Long, String> prevProcedureAnim = new HashMap<>();

	public static final ArmorMaterial ARMOR_MATERIAL = new ArmorMaterial(
		${data.maxDamage},
		Map.of(
			ArmorType.BOOTS, ${data.damageValueBoots},
			ArmorType.LEGGINGS, ${data.damageValueLeggings},
			ArmorType.CHESTPLATE, ${data.damageValueBody},
			ArmorType.HELMET, ${data.damageValueHelmet},
			ArmorType.BODY, ${data.damageValueBody}
		),
		${data.enchantability},
		<#if data.equipSound?has_content && data.equipSound.getUnmappedValue()?has_content>
		DeferredHolder.create(Registries.SOUND_EVENT, Identifier.parse("${data.equipSound}")),
		<#else>
		BuiltInRegistries.SOUND_EVENT.wrapAsHolder(SoundEvents.EMPTY),
		</#if>
		${data.toughness}f,
		${data.knockbackResistance}f,
		TagKey.create(Registries.ITEM, Identifier.parse("${modid}:${registryname}_repair_items")),
		ResourceKey.create(EquipmentAssets.ROOT_ID, Identifier.parse("${modid}:${registryname}"))
	);

	private ${name}Item(Item.Properties properties) {
		super(properties);
		GeoItem.registerSyncedAnimatable(this);
	}

	<#if data.enableHelmet>
	public static class Helmet extends ${name}Item {
		public Helmet(Item.Properties properties) {
			super(properties<#if data.helmetImmuneToFire>.fireResistant()</#if>.humanoidArmor(ARMOR_MATERIAL, ArmorType.HELMET));
		}

		<#if data.helmetSpecialInfo?has_content>
		@Override
		public void appendHoverText(ItemStack itemstack, Item.TooltipContext context, TooltipDisplay tooltipDisplay, Consumer<Component> tooltip, TooltipFlag flag) {
			super.appendHoverText(itemstack, context, tooltipDisplay, tooltip, flag);
			<#list data.helmetSpecialInfo as entry>
			tooltip.accept(Component.literal("${JavaConventions.escapeStringForJava(entry)}"));
			</#list>
		}
		</#if>
	}
	</#if>

	<#if data.enableBody>
	public static class Chestplate extends ${name}Item {
		public Chestplate(Item.Properties properties) {
			super(properties<#if data.bodyImmuneToFire>.fireResistant()</#if>.humanoidArmor(ARMOR_MATERIAL, ArmorType.CHESTPLATE));
		}

		<#if data.bodySpecialInfo?has_content>
		@Override
		public void appendHoverText(ItemStack itemstack, Item.TooltipContext context, TooltipDisplay tooltipDisplay, Consumer<Component> tooltip, TooltipFlag flag) {
			super.appendHoverText(itemstack, context, tooltipDisplay, tooltip, flag);
			<#list data.bodySpecialInfo as entry>
			tooltip.accept(Component.literal("${JavaConventions.escapeStringForJava(entry)}"));
			</#list>
		}
		</#if>
	}
	</#if>

	<#if data.enableLeggings>
	public static class Leggings extends ${name}Item {
		public Leggings(Item.Properties properties) {
			super(properties<#if data.leggingsImmuneToFire>.fireResistant()</#if>.humanoidArmor(ARMOR_MATERIAL, ArmorType.LEGGINGS));
		}

		<#if data.leggingsSpecialInfo?has_content>
		@Override
		public void appendHoverText(ItemStack itemstack, Item.TooltipContext context, TooltipDisplay tooltipDisplay, Consumer<Component> tooltip, TooltipFlag flag) {
			super.appendHoverText(itemstack, context, tooltipDisplay, tooltip, flag);
			<#list data.leggingsSpecialInfo as entry>
			tooltip.accept(Component.literal("${JavaConventions.escapeStringForJava(entry)}"));
			</#list>
		}
		</#if>
	}
	</#if>

	<#if data.enableBoots>
	public static class Boots extends ${name}Item {
		public Boots(Item.Properties properties) {
			super(properties<#if data.bootsImmuneToFire>.fireResistant()</#if>.humanoidArmor(ARMOR_MATERIAL, ArmorType.BOOTS));
		}

		<#if data.bootsSpecialInfo?has_content>
		@Override
		public void appendHoverText(ItemStack itemstack, Item.TooltipContext context, TooltipDisplay tooltipDisplay, Consumer<Component> tooltip, TooltipFlag flag) {
			super.appendHoverText(itemstack, context, tooltipDisplay, tooltip, flag);
			<#list data.bootsSpecialInfo as entry>
			tooltip.accept(Component.literal("${JavaConventions.escapeStringForJava(entry)}"));
			</#list>
		}
		</#if>
	}
	</#if>

	@Override
	public void createGeoRenderer(Consumer<GeoRenderProvider> consumer) {
		consumer.accept(new GeoRenderProvider() {
			private ${name}ArmorRenderer renderer;

			@Override
			public GeoArmorRenderer<?, ?> getGeoArmorRenderer(ItemStack itemStack, EquipmentSlot equipmentSlot) {
				if (this.renderer == null)
					this.renderer = new ${name}ArmorRenderer();
				return this.renderer;
			}
		});
	}

	private static final String IDLE_ANIMATION = "${data.idle!""}";

	/** The requested one-shot animation, straight off the rendered stack's own data - never a shared field. */
	private static String readGeckoAnim(@Nullable ItemStack stack) {
		if (stack == null)
			return "empty";
		String animation = stack.getOrDefault(DataComponents.CUSTOM_DATA, CustomData.EMPTY).copyTag().getStringOr("geckoAnim", "");
		return animation.isEmpty() ? "empty" : animation;
	}

	private PlayState predicate(AnimationTest<${name}Item> event) {
		if (!readGeckoAnim(event.getData(${name}ArmorRenderer.STACK)).equals("empty"))
			return PlayState.STOP;

		// No idle name configured — render static armor (limb poses still apply)
		if (IDLE_ANIMATION == null || IDLE_ANIMATION.isBlank())
			return PlayState.STOP;

		event.controller().setAnimation(RawAnimation.begin().thenLoop(IDLE_ANIMATION));

		LivingEntity entity = event.getData(${name}ArmorRenderer.WEARER);

		if (entity instanceof ArmorStand) {
			return PlayState.CONTINUE;
		}

		<#if data.fullyEquipped>
		Set<Item> wornArmor = new ObjectOpenHashSet<>();

		if (entity != null) {
			for (EquipmentSlot slot : new EquipmentSlot[] { EquipmentSlot.FEET, EquipmentSlot.LEGS, EquipmentSlot.CHEST, EquipmentSlot.HEAD }) {
				ItemStack stack = entity.getItemBySlot(slot);
				if (stack.isEmpty())
					return PlayState.STOP;

				wornArmor.add(stack.getItem());
			}
		} else {
			return PlayState.STOP;
		}

		boolean isWearingAll = wornArmor.containsAll(ObjectArrayList.of(
		<#if data.enableBoots>
		${JavaModName}Items.${(registryname)?upper_case}_BOOTS.get()
		</#if><#if data.enableBoots && (data.enableLeggings || data.enableBody || data.enableHelmet)>,</#if>
		<#if data.enableLeggings>
		${JavaModName}Items.${(registryname)?upper_case}_LEGGINGS.get()
		</#if><#if data.enableLeggings && (data.enableBody || data.enableHelmet)>,</#if>
		<#if data.enableBody>
		${JavaModName}Items.${(registryname)?upper_case}_CHESTPLATE.get()
		</#if><#if data.enableBody && data.enableHelmet>,</#if>
		<#if data.enableHelmet>
		${JavaModName}Items.${(registryname)?upper_case}_HELMET.get()
		</#if>));
		return isWearingAll ? PlayState.CONTINUE : PlayState.STOP;
		<#else>
		return PlayState.CONTINUE;
		</#if>
	}

	private PlayState procedurePredicate(AnimationTest<${name}Item> event) {
		ItemStack armorStack = event.getData(${name}ArmorRenderer.STACK);
		long stackId = armorStack == null ? 0L : GeoItem.getId(armorStack);
		String animationprocedure = readGeckoAnim(armorStack);
		String prevAnim = prevProcedureAnim.getOrDefault(stackId, "empty");

		// Guard blank procedure names — same GeckoLib empty-animation crash
		if (animationprocedure.isBlank() || animationprocedure.equals("empty")) {
			prevProcedureAnim.put(stackId, "empty");
			return PlayState.STOP;
		}

		boolean shouldPlay = hasPlayOnceAnimationFinished(event.controller())
				|| !animationprocedure.equals(prevAnim);

		if (shouldPlay) {
			if (!animationprocedure.equals(prevAnim))
				event.controller().reset();
			event.controller().setAnimation(RawAnimation.begin().thenPlay(animationprocedure));
			if (hasPlayOnceAnimationFinished(event.controller())) {
				animationprocedure = "empty";
				CustomData.update(DataComponents.CUSTOM_DATA, armorStack, tag -> tag.putString("geckoAnim", ""));
				event.controller().reset();
			}

			LivingEntity entity = event.getData(${name}ArmorRenderer.WEARER);

			if (entity instanceof ArmorStand) {
				prevProcedureAnim.put(stackId, animationprocedure);
				return PlayState.CONTINUE;
			}

			<#if data.fullyEquipped>
			Set<Item> wornArmor = new ObjectOpenHashSet<>();

			if (entity != null) {
				for (EquipmentSlot slot : new EquipmentSlot[] { EquipmentSlot.FEET, EquipmentSlot.LEGS, EquipmentSlot.CHEST, EquipmentSlot.HEAD }) {
					ItemStack stack = entity.getItemBySlot(slot);
					if (stack.isEmpty())
						return PlayState.STOP;

					wornArmor.add(stack.getItem());
				}
			} else {
				return PlayState.STOP;
			}

			boolean isWearingAll = wornArmor.containsAll(ObjectArrayList.of(
			<#if data.enableBoots>
			${JavaModName}Items.${(registryname)?upper_case}_BOOTS.get()
			</#if><#if data.enableBoots && (data.enableLeggings || data.enableBody || data.enableHelmet)>,</#if>
			<#if data.enableLeggings>
			${JavaModName}Items.${(registryname)?upper_case}_LEGGINGS.get()
			</#if><#if data.enableLeggings && (data.enableBody || data.enableHelmet)>,</#if>
			<#if data.enableBody>
			${JavaModName}Items.${(registryname)?upper_case}_CHESTPLATE.get()
			</#if><#if data.enableBody && data.enableHelmet>,</#if>
			<#if data.enableHelmet>
			${JavaModName}Items.${(registryname)?upper_case}_HELMET.get()
			</#if>));
			prevProcedureAnim.put(stackId, animationprocedure);
			return isWearingAll ? PlayState.CONTINUE : PlayState.STOP;
			<#else>
			prevProcedureAnim.put(stackId, animationprocedure);
			return PlayState.CONTINUE;
			</#if>
		}

		prevProcedureAnim.put(stackId, animationprocedure);
		return PlayState.CONTINUE;
	}

	<#-- GeckoLib 5 holds an animation on its last frame by pinning the timeline to the
	     animation's end, so hasAnimationFinished() is true the whole time it is held (GeckoLib 4
	     pauses it instead), and also for a moment at every cycle boundary of a looping one.
	     Only a play-once animation should hand back to idle - otherwise a held animation snaps
	     back the moment it reaches its last frame. thenPlay() queues LoopType.DEFAULT, so the
	     animation JSON's own loop type decides. -->
	private static boolean hasPlayOnceAnimationFinished(AnimationController<?> controller) {
		if (!controller.hasAnimationFinished())
			return false;
		AnimationPoint point = controller.getCurrentAnimationPoint();
		if (point == null)
			return true;
		LoopType loopType = point.loopType() == LoopType.DEFAULT ? point.animation().loopType() : point.loopType();
		return loopType != LoopType.HOLD_ON_LAST_FRAME && loopType != LoopType.LOOP;
	}

	<#if data.getValidAnimationStates()?has_content>
	/**
	 * Level-based alternative to the one-shot {@code procedurePredicate}: holds the
	 * animation mapped to the state currently stored on the rendered item's own data,
	 * so a tick procedure only ever has to write the state once instead of re-driving
	 * setControllerAnimation-style triggers every tick.
	 */
	private String stateAnimationFor(int state) {
		<#list data.getValidAnimationStates() as entry>
		if (state == ${entry.state}) return "${JavaConventions.escapeStringForJava(entry.animation)}";
		</#list>
		return "empty";
	}

	String prevState = "empty";
	private PlayState statePredicate(AnimationTest<${name}Item> event) {
		ItemStack stack = event.getData(${name}ArmorRenderer.STACK);
		int state = stack == null ? 0 : stack.getOrDefault(DataComponents.CUSTOM_DATA, CustomData.EMPTY).copyTag().getIntOr("GeckoLibArmorState", 0);
		String animation = stateAnimationFor(state);

		if (animation.equals("empty")) {
			prevState = "empty";
			return PlayState.STOP;
		}

		if (!animation.equals(prevState))
			event.controller().reset();

		event.controller().setAnimation(RawAnimation.begin().thenLoop(animation));
		prevState = animation;
		return PlayState.CONTINUE;
	}
	</#if>

	@Override
	public void registerControllers(AnimatableManager.ControllerRegistrar data) {
		// Transition 0: if an animation name is missing, GeckoLib returns null timeline
		// instead of crashing in AnimationTimeline.create (getLast on empty stages).
		data.add(new AnimationController<>("controller", 0, this::predicate));
		data.add(new AnimationController<>("procedureController", 0, this::procedurePredicate));
		<#if data.getValidAnimationStates()?has_content>
		data.add(new AnimationController<>("stateController", 0, this::statePredicate));
		</#if>
	}

	@Override
	public AnimatableInstanceCache getAnimatableInstanceCache() {
		return this.cache;
	}
}
<#-- @formatter:on -->
