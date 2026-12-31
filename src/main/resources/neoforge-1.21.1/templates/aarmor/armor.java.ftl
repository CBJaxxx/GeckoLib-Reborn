<#-- @formatter:off -->
<#include "../mcitems.ftl">
<#include "../procedures.java.ftl">

package ${package}.item;

import javax.annotation.Nullable;

import net.minecraft.sounds.SoundEvent;
import java.util.function.Consumer;
import net.minecraft.client.model.Model;

import software.bernie.geckolib.animation.AnimatableManager;

@EventBusSubscriber(bus = EventBusSubscriber.Bus.MOD) public class ${name}Item extends ArmorItem implements GeoItem {
	private final AnimatableInstanceCache cache = GeckoLibUtil.createInstanceCache(this);

	<#-- Per-stack, keyed by GeoItem's own per-ItemStack id - NOT a plain instance field.
	     Items are singletons (one Java object per armor slot type, shared by every wearer),
	     so a plain field here would let one player's animation trigger bleed into every
	     other stack of the same armor piece. The requested animation itself lives directly
	     on the ItemStack's own CustomData ("geckoAnim"), so it needs no such map. -->
	private final Map<Long, String> prevProcedureAnim = new HashMap<>();

	public static Holder<ArmorMaterial> ARMOR_MATERIAL = null;

	@SubscribeEvent public static void registerArmorMaterial(RegisterEvent event) {
		event.register(Registries.ARMOR_MATERIAL, registerHelper -> {
			ArmorMaterial armorMaterial = new ArmorMaterial(
				Util.make(new EnumMap<>(ArmorItem.Type.class), map -> {
					map.put(ArmorItem.Type.BOOTS, ${data.damageValueBoots});
					map.put(ArmorItem.Type.LEGGINGS, ${data.damageValueLeggings});
					map.put(ArmorItem.Type.CHESTPLATE, ${data.damageValueBody});
					map.put(ArmorItem.Type.HELMET, ${data.damageValueHelmet});
					map.put(ArmorItem.Type.BODY, ${data.damageValueBody});
				}),
				${data.enchantability},
				<#if data.equipSound?has_content && data.equipSound.getUnmappedValue()?has_content>
				DeferredHolder.create(Registries.SOUND_EVENT, ResourceLocation.parse("${data.equipSound}")),
				<#else>
				BuiltInRegistries.SOUND_EVENT.wrapAsHolder(SoundEvents.EMPTY),
				</#if>
				() -> ${mappedMCItemsToIngredient(data.repairItems)},
				List.of(new ArmorMaterial.Layer(ResourceLocation.parse("${modid}:${data.armorTextureFile}"))),
				${data.toughness}f,
				${data.knockbackResistance}f
			);
			registerHelper.register(ResourceLocation.parse("${modid}:${registryname}"), armorMaterial);
			ARMOR_MATERIAL = BuiltInRegistries.ARMOR_MATERIAL.wrapAsHolder(armorMaterial);
		});
	}

	public ${name}Item(ArmorItem.Type type, Item.Properties properties) {
		super(ARMOR_MATERIAL, type, properties);
	}

	@Override
    public void createGeoRenderer(Consumer<GeoRenderProvider> consumer) {
    	consumer.accept(new GeoRenderProvider() {
    		private ${name}ArmorRenderer renderer;

    		@Override
    		public <T extends LivingEntity> HumanoidModel<?> getGeoArmorRenderer(T livingEntity, ItemStack itemStack, EquipmentSlot equipmentSlot, HumanoidModel<T> original) {
    			if (this.renderer == null)
    				this.renderer = new ${name}ArmorRenderer();
    			return this.renderer;
    		}
    	});
    }

	@Override @OnlyIn(Dist.CLIENT) public void appendHoverText(ItemStack itemstack, Item.TooltipContext context, List<Component> list, TooltipFlag flag) {
		super.appendHoverText(itemstack, context, list, flag);
		<#if data.helmetSpecialInfo?has_content>
		if (itemstack.getItem() instanceof ${name}Item armor && armor.getType() == ArmorItem.Type.HELMET) {
			<#list data.helmetSpecialInfo as entry>
			list.add(Component.literal("${JavaConventions.escapeStringForJava(entry)}"));
			</#list>
		}
		</#if>
		<#if data.bodySpecialInfo?has_content>
		if (itemstack.getItem() instanceof ${name}Item armor && armor.getType() == ArmorItem.Type.CHESTPLATE) {
			<#list data.bodySpecialInfo as entry>
			list.add(Component.literal("${JavaConventions.escapeStringForJava(entry)}"));
			</#list>
		}
		</#if>
		<#if data.leggingsSpecialInfo?has_content>
		if (itemstack.getItem() instanceof ${name}Item armor && armor.getType() == ArmorItem.Type.LEGGINGS) {
			<#list data.leggingsSpecialInfo as entry>
			list.add(Component.literal("${JavaConventions.escapeStringForJava(entry)}"));
			</#list>
		}
		</#if>
		<#if data.bootsSpecialInfo?has_content>
		if (itemstack.getItem() instanceof ${name}Item armor && armor.getType() == ArmorItem.Type.BOOTS) {
			<#list data.bootsSpecialInfo as entry>
			list.add(Component.literal("${JavaConventions.escapeStringForJava(entry)}"));
			</#list>
		}
		</#if>
	}

	/** The requested one-shot animation, straight off the rendered stack's own data - never a shared field. */
	private static String readGeckoAnim(ItemStack stack) {
		String animation = stack.getOrDefault(DataComponents.CUSTOM_DATA, CustomData.EMPTY).copyTag().getString("geckoAnim");
		return animation.isEmpty() ? "empty" : animation;
	}

	private PlayState predicate(software.bernie.geckolib.animation.AnimationState event) {
	ItemStack armorStack = (ItemStack) event.getData(DataTickets.ITEMSTACK);
	if (readGeckoAnim(armorStack).equals("empty")) {
		event.getController().setAnimation(RawAnimation.begin().thenLoop("${data.idle}"));

		Entity entity = (Entity) event.getData(DataTickets.ENTITY);

		if (entity instanceof ArmorStand) {
			return PlayState.CONTINUE;
		}

		<#if data.fullyEquipped>
			Set<Item> wornArmor = new ObjectOpenHashSet<>();

			if (entity instanceof LivingEntity living) {
				for (ItemStack stack : living.getArmorSlots()) {
					if (stack.isEmpty())
						return PlayState.STOP;

					wornArmor.add(stack.getItem());
				}
			}
		</#if>

		<#if data.fullyEquipped>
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
		</#if>

		return <#if data.fullyEquipped>isWearingAll ? PlayState.CONTINUE : PlayState.STOP<#else>PlayState.CONTINUE</#if>;
		}
		return PlayState.STOP;
	}

	private PlayState procedurePredicate(software.bernie.geckolib.animation.AnimationState event) {
		ItemStack armorStack = (ItemStack) event.getData(DataTickets.ITEMSTACK);
		long stackId = GeoItem.getId(armorStack);
		String animationprocedure = readGeckoAnim(armorStack);
		String prevAnim = prevProcedureAnim.getOrDefault(stackId, "empty");

		if (!animationprocedure.equals("empty") && event.getController().getAnimationState() == AnimationController.State.STOPPED || (!animationprocedure.equals(prevAnim) && !animationprocedure.equals("empty"))) {
			if (!animationprocedure.equals(prevAnim))
				event.getController().forceAnimationReset();
			event.getController().setAnimation(RawAnimation.begin().thenPlay(animationprocedure));
			if (event.getController().getAnimationState() == AnimationController.State.STOPPED) {
				animationprocedure = "empty";
				CustomData.update(DataComponents.CUSTOM_DATA, armorStack, tag -> tag.putString("geckoAnim", ""));
				event.getController().forceAnimationReset();
			}

			Entity entity = (Entity) event.getData(DataTickets.ENTITY);

			if (entity instanceof ArmorStand) {
				return PlayState.CONTINUE;
			}

			<#if data.fullyEquipped>
				Set<Item> wornArmor = new ObjectOpenHashSet<>();

				if (entity instanceof LivingEntity living) {
					for (ItemStack stack : living.getArmorSlots()) {
						if (stack.isEmpty())
							return PlayState.STOP;

						wornArmor.add(stack.getItem());
					}
				}
			</#if>

			<#if data.fullyEquipped>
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
			</#if>

			prevProcedureAnim.put(stackId, animationprocedure);
			return <#if data.fullyEquipped>isWearingAll ? PlayState.CONTINUE : PlayState.STOP<#else>PlayState.CONTINUE</#if>;
		} else if (animationprocedure.equals("empty")) {
			prevProcedureAnim.put(stackId, "empty");
			return PlayState.STOP;
		}
		prevProcedureAnim.put(stackId, animationprocedure);
		return PlayState.CONTINUE;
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
	private PlayState statePredicate(software.bernie.geckolib.animation.AnimationState event) {
		ItemStack stack = (ItemStack) event.getData(DataTickets.ITEMSTACK);
		int state = stack.getOrDefault(DataComponents.CUSTOM_DATA, CustomData.EMPTY).copyTag().getInt("GeckoLibArmorState");
		String animation = stateAnimationFor(state);

		if (animation.equals("empty")) {
			prevState = "empty";
			return PlayState.STOP;
		}

		if (!animation.equals(prevState))
			event.getController().forceAnimationReset();

		event.getController().setAnimation(RawAnimation.begin().thenLoop(animation));
		prevState = animation;
		return PlayState.CONTINUE;
	}
	</#if>

	@Override
	public void registerControllers(AnimatableManager.ControllerRegistrar data) {
		data.add(new AnimationController(this, "controller", 5, this::predicate));
		data.add(new AnimationController(this, "procedureController", 5, this::procedurePredicate));
		<#if data.getValidAnimationStates()?has_content>
		data.add(new AnimationController(this, "stateController", 5, this::statePredicate));
		</#if>
	}

	@Override
	public AnimatableInstanceCache getAnimatableInstanceCache() {
		return this.cache;
	}

}
<#-- @formatter:on -->