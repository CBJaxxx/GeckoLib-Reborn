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
<#include "../mcitems.ftl">
<#include "../procedures.java.ftl">

package ${package}.item;

import javax.annotation.Nullable;

import net.minecraft.sounds.SoundEvent;
import java.util.function.Consumer;
import net.minecraft.client.model.Model;

import software.bernie.geckolib.core.animation.AnimatableManager;

public class ${name}Item extends ArmorItem implements GeoItem {
	private final AnimatableInstanceCache cache = GeckoLibUtil.createInstanceCache(this);

	<#-- Per-stack, keyed by GeoItem's own per-ItemStack id - NOT a plain instance field.
	     Items are singletons (one Java object per armor slot type, shared by every wearer),
	     so a plain field here would let one player's animation trigger bleed into every
	     other stack of the same armor piece. The requested animation itself lives directly
	     on the ItemStack's own NBT ("geckoAnim"), so it needs no such map. -->
	private final Map<Long, String> prevProcedureAnim = new HashMap<>();

	public ${name}Item(ArmorItem.Type type, Item.Properties properties) {
		super(new ArmorMaterial() {
			@Override public int getDurabilityForType(ArmorItem.Type type) {
				return new int[]{13, 15, 16, 11}[type.getSlot().getIndex()] * ${data.maxDamage};
			}

			@Override public int getDefenseForType(ArmorItem.Type type) {
				return new int[] { ${data.damageValueBoots}, ${data.damageValueLeggings}, ${data.damageValueBody}, ${data.damageValueHelmet} }[type.getSlot().getIndex()];
			}

			@Override public int getEnchantmentValue() {
				return ${data.enchantability};
			}

			@Override public SoundEvent getEquipSound() {
				<#if data.equipSound?? && data.equipSound.getUnmappedValue()?has_content>
				return ForgeRegistries.SOUND_EVENTS.getValue(ResourceLocation.parse("${data.equipSound}"));
				<#else>
				return SoundEvents.EMPTY;
				</#if>
			}

			@Override public Ingredient getRepairIngredient() {
				return ${mappedMCItemsToIngredient(data.repairItems)};
			}

			@Override public String getName() {
				return "${registryname}";
			}

			@Override public float getToughness() {
				return ${data.toughness}f;
			}

			@Override public float getKnockbackResistance() {
				return ${data.knockbackResistance}f;
			}
		}, type, properties);
	}

	@Override
	public void initializeClient(Consumer<IClientItemExtensions> consumer) {
		consumer.accept(new IClientItemExtensions() {
			private GeoArmorRenderer<?> renderer;

			@Override
			public HumanoidModel<?> getHumanoidArmorModel(LivingEntity livingEntity, ItemStack itemStack, EquipmentSlot equipmentSlot, HumanoidModel<?> original) {
				if (this.renderer == null)
					this.renderer = new ${name}ArmorRenderer();

				this.renderer.prepForRender(livingEntity, itemStack, equipmentSlot, original);

				return this.renderer;
			}
		});
	}

	@Override
	public void appendHoverText(ItemStack itemstack, Level world, List<Component> list, TooltipFlag flag) {
		super.appendHoverText(itemstack, world, list, flag);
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
		String animation = stack.getOrCreateTag().getString("geckoAnim");
		return animation.isEmpty() ? "empty" : animation;
	}

	private PlayState predicate(software.bernie.geckolib.core.animation.AnimationState event) {
	ItemStack armorStack = (ItemStack) event.getData(DataTickets.ITEMSTACK);
	if (readGeckoAnim(armorStack).equals("empty")) {
		event.getController().setAnimation(RawAnimation.begin().thenLoop("${data.idle}"));

		Entity entity = (Entity) event.getData(DataTickets.ENTITY);

		if (entity instanceof ArmorStand) {
			return PlayState.CONTINUE;
		}

		<#if data.fullyEquipped>
			Set<Item> wornArmor = new ObjectOpenHashSet<>();

			for (ItemStack stack : entity.getArmorSlots()) {
				if (stack.isEmpty())
					return PlayState.STOP;

				wornArmor.add(stack.getItem());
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
		</#if><#if data.enableBody && data.enableBoots>,</#if>
		<#if data.enableBoots> 
		${JavaModName}Items.${(registryname)?upper_case}_HELMET.get()
		</#if>));
		</#if>

		return <#if data.fullyEquipped>isWearingAll ? PlayState.CONTINUE : PlayState.STOP<#else>PlayState.CONTINUE</#if>;
		}
		return PlayState.STOP;
	}

	private PlayState procedurePredicate(software.bernie.geckolib.core.animation.AnimationState event) {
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
				armorStack.getOrCreateTag().putString("geckoAnim", "");
				event.getController().forceAnimationReset();
			}

			Entity entity = (Entity) event.getData(DataTickets.ENTITY);

			if (entity instanceof ArmorStand) {
				return PlayState.CONTINUE;
			}

			<#if data.fullyEquipped>
				Set<Item> wornArmor = new ObjectOpenHashSet<>();

				for (ItemStack stack : entity.getArmorSlots()) {
					if (stack.isEmpty())
						return PlayState.STOP;

					wornArmor.add(stack.getItem());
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
			</#if><#if data.enableBody && data.enableBoots>,</#if>
			<#if data.enableBoots>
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
	private PlayState statePredicate(software.bernie.geckolib.core.animation.AnimationState event) {
		ItemStack stack = (ItemStack) event.getData(DataTickets.ITEMSTACK);
		int state = stack.getOrCreateTag().getInt("GeckoLibArmorState");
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