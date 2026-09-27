<#-- @formatter:off -->
package ${package}.block.entity;

<#assign regname = data.getModElement().getRegistryName()>

import javax.annotation.Nullable;

import software.bernie.geckolib.animation.AnimatableManager;
import software.bernie.geckolib.animation.AnimationState;

public class ${name}TileEntity extends RandomizableContainerBlockEntity implements GeoBlockEntity, WorldlyContainer {
	private final AnimatableInstanceCache cache = GeckoLibUtil.createInstanceCache(this);
	private NonNullList<ItemStack> stacks = NonNullList.<ItemStack>withSize(${data.inventorySize}, ItemStack.EMPTY);
	private final SidedInvWrapper handler = new SidedInvWrapper(this, null);
	<#if data.hasBlockstates()>
	public int blockstateNew = this.getBlockState().getValue(${name}Block.BLOCKSTATE);
	private int blockstateOld = this.getBlockState().getValue(${name}Block.BLOCKSTATE);
    </#if>

	public ${name}TileEntity(BlockPos pos, BlockState state) {
		super(${JavaModName}BlockEntities.${(regname)?upper_case}.get(), pos, state);
	}

	private PlayState predicate(AnimationState event) {
	    <#if data.hasBlockstates()>
	    blockstateNew = this.getBlockState().getValue(${name}Block.BLOCKSTATE);
	    if (blockstateOld != blockstateNew) {
	        event.getController().forceAnimationReset();
	        blockstateOld = blockstateNew;
	        return PlayState.STOP;
	    }
	    </#if>
	    String animationprocedure = ("" + this.getBlockState().getValue(${name}Block.ANIMATION));
		if (animationprocedure.equals("0")) {
		    return event.setAndContinue(RawAnimation.begin().thenLoop(animationprocedure));
		}
	    return PlayState.STOP;
	}

    String prevAnim = "0";
    boolean resumedAfterLoad = false;
	private PlayState procedurePredicate(AnimationState event) {
	    String animationprocedure = ("" + this.getBlockState().getValue(${name}Block.ANIMATION));

	    <#-- GeckoLib keeps no record of playback position outside this in-memory controller,
	         so a block entity reconstructed from disk (e.g. rejoining the world) has no idea
	         a non-idle animation was already played through and held before, and would replay
	         it from frame 0. Instead the controller jumps straight to the animation's end the
	         moment it starts running (see ResumableAnimationController), so a held animation is
	         already on its last frame the first time it is drawn. -->
	    if (!resumedAfterLoad) {
	        resumedAfterLoad = true;
	        if (!animationprocedure.equals("0") && event.getController() instanceof ResumableAnimationController resumable)
	            resumable.skipToEndOnStart();
	    }

		if (!animationprocedure.equals("0") && event.getController().getAnimationState() == AnimationController.State.STOPPED || (!animationprocedure.equals(prevAnim) && !animationprocedure.equals("0"))) {
		    if (!animationprocedure.equals(prevAnim))
                event.getController().forceAnimationReset();
			event.getController().setAnimation(RawAnimation.begin().thenPlay(animationprocedure));
	        if (event.getController().getAnimationState() == AnimationController.State.STOPPED) {
				if (this.getBlockState().getBlock().getStateDefinition().getProperty("animation") instanceof IntegerProperty _integerProp)
					level.setBlock(this.getBlockPos(), this.getBlockState().setValue(_integerProp, 0), 3);
			    event.getController().forceAnimationReset();
		    }
		} else if (animationprocedure.equals("0")) {
		    prevAnim = "0";
		    return PlayState.STOP;
		}
		prevAnim = animationprocedure;
		return PlayState.CONTINUE;
	}

	@Override
	public void registerControllers(AnimatableManager.ControllerRegistrar data) {
		data.add(new AnimationController<${name}TileEntity>(this, "controller", 0, this::predicate));
		data.add(new ResumableAnimationController(this, "procedurecontroller", 0, this::procedurePredicate));
	}

	<#-- Speeding the controller up can't do this: its time is speed * (now - start), so the speed
	     scales all elapsed time and putting it back to 1 rewinds the animation. Moving the start
	     back by the animation's length is a real seek, after which time runs normally - a held
	     animation stays on its last frame, a looping one carries on looping. -->
	private static class ResumableAnimationController extends AnimationController<${name}TileEntity> {
		private boolean skipToEndPending = false;

		ResumableAnimationController(${name}TileEntity animatable, String name, int transitionTickTime, AnimationStateHandler<${name}TileEntity> animationHandler) {
			super(animatable, name, transitionTickTime, animationHandler);
		}

		void skipToEndOnStart() {
			this.skipToEndPending = true;
		}

		@Override
		protected double adjustTick(double tick) {
			double adjustedTick = super.adjustTick(tick);
			if (this.skipToEndPending && this.animationState == State.RUNNING && this.currentAnimation != null) {
				this.skipToEndPending = false;
				double speed = this.animationSpeedModifier.apply(this.animatable);
				if (speed > 0) {
					double length = this.currentAnimation.animation().length();
					this.tickOffset -= length / speed;
					adjustedTick += length;
				}
			}
			return adjustedTick;
		}
	}

	@Override
	public AnimatableInstanceCache getAnimatableInstanceCache() {
		return this.cache;
	}

	@Override public void loadAdditional(CompoundTag compound, HolderLookup.Provider lookupProvider) {
		super.loadAdditional(compound, lookupProvider);

		if (!this.tryLoadLootTable(compound))
			this.stacks = NonNullList.withSize(this.getContainerSize(), ItemStack.EMPTY);

		ContainerHelper.loadAllItems(compound, this.stacks, lookupProvider);

		<#if data.hasEnergyStorage>
		if(compound.get("energyStorage") instanceof IntTag intTag)
			energyStorage.deserializeNBT(lookupProvider, intTag);
		</#if>

		<#if data.isFluidTank>
		if(compound.get("fluidTank") instanceof CompoundTag compoundTag)
			fluidTank.readFromNBT(lookupProvider, compoundTag);
		</#if>
	}

	@Override public void saveAdditional(CompoundTag compound, HolderLookup.Provider lookupProvider) {
		super.saveAdditional(compound, lookupProvider);

		if (!this.trySaveLootTable(compound)) {
			ContainerHelper.saveAllItems(compound, this.stacks, lookupProvider);
		}

		<#if data.hasEnergyStorage>
		compound.put("energyStorage", energyStorage.serializeNBT(lookupProvider));
		</#if>

		<#if data.isFluidTank>
		compound.put("fluidTank", fluidTank.writeToNBT(lookupProvider, new CompoundTag()));
		</#if>
	}

	@Override public ClientboundBlockEntityDataPacket getUpdatePacket() {
		return ClientboundBlockEntityDataPacket.create(this);
	}

	@Override public CompoundTag getUpdateTag(HolderLookup.Provider lookupProvider) {
		return this.saveWithFullMetadata(lookupProvider);
	}

	@Override public int getContainerSize() {
		return stacks.size();
	}

	@Override public boolean isEmpty() {
		for (ItemStack itemstack : this.stacks)
			if (!itemstack.isEmpty())
				return false;
		return true;
	}

	@Override public Component getDefaultName() {
		return Component.literal("${registryname}");
	}

	@Override public int getMaxStackSize() {
		return ${data.inventoryStackSize};
	}

	@Override public AbstractContainerMenu createMenu(int id, Inventory inventory) {
		<#if !data.guiBoundTo?has_content || data.guiBoundTo == "<NONE>" || !(data.guiBoundTo)?has_content>
		return ChestMenu.threeRows(id, inventory);
		<#else>
		return new ${data.guiBoundTo}Menu(id, inventory, new FriendlyByteBuf(Unpooled.buffer()).writeBlockPos(this.worldPosition));
		</#if>
	}

	@Override public Component getDisplayName() {
		return Component.literal("${data.name}");
	}

	@Override protected NonNullList<ItemStack> getItems() {
		return this.stacks;
	}

	@Override protected void setItems(NonNullList<ItemStack> stacks) {
		this.stacks = stacks;
	}

	@Override public boolean canPlaceItem(int index, ItemStack stack) {
		<#list data.inventoryOutSlotIDs as id>
		if (index == ${id})
			return false;
		</#list>
		return true;
	}

	<#-- START: WorldlyContainer -->
	@Override public int[] getSlotsForFace(Direction side) {
		return IntStream.range(0, this.getContainerSize()).toArray();
	}

	@Override public boolean canPlaceItemThroughFace(int index, ItemStack stack, @Nullable Direction direction) {
		return this.canPlaceItem(index, stack);
	}

	@Override public boolean canTakeItemThroughFace(int index, ItemStack stack, Direction direction) {
		<#list data.inventoryInSlotIDs as id>
		if (index == ${id})
			return false;
        </#list>
		return true;
	}
	<#-- END: WorldlyContainer -->

	public SidedInvWrapper getItemHandler() {
		return handler;
	}

	<#if data.hasEnergyStorage>
	private final EnergyStorage energyStorage = new EnergyStorage(${data.energyCapacity}, ${data.energyMaxReceive}, ${data.energyMaxExtract}, ${data.energyInitial}) {
		@Override public int receiveEnergy(int maxReceive, boolean simulate) {
			int retval = super.receiveEnergy(maxReceive, simulate);
			if(!simulate) {
				setChanged();
				level.sendBlockUpdated(worldPosition, level.getBlockState(worldPosition), level.getBlockState(worldPosition), 2);
			}
			return retval;
		}

		@Override public int extractEnergy(int maxExtract, boolean simulate) {
			int retval = super.extractEnergy(maxExtract, simulate);
			if(!simulate) {
				setChanged();
				level.sendBlockUpdated(worldPosition, level.getBlockState(worldPosition), level.getBlockState(worldPosition), 2);
			}
			return retval;
		}
	};

	public EnergyStorage getEnergyStorage() {
		return energyStorage;
	}
	</#if>

	<#if data.isFluidTank>
	    private final FluidTank fluidTank = new FluidTank(${data.fluidCapacity}
		    <#if data.fluidRestrictions?has_content>, fs -> {
		        <#list data.fluidRestrictions as fluidRestriction>
                    <#if fluidRestriction.getUnmappedValue().startsWith("CUSTOM:")>
				        if(fs.getFluid() == ${JavaModName}Fluids.<#if fluidRestriction.getUnmappedValue().endsWith(":Flowing")>FLOWING_</#if>${generator.getRegistryNameForModElement(fluidRestriction.getUnmappedValue()?remove_beginning("CUSTOM:")?remove_ending(":Flowing"))?upper_case}.get()) return true;
                    <#else>
				        if(fs.getFluid() == Fluids.${fluidRestriction}) return true;
                    </#if>
                </#list>
		            return false;
	            }
		    </#if>
	    ) {
		@Override protected void onContentsChanged() {
			super.onContentsChanged();
			setChanged();
			level.sendBlockUpdated(worldPosition, level.getBlockState(worldPosition), level.getBlockState(worldPosition), 2);
		}
	};

	public FluidTank getFluidTank() {
		return fluidTank;
	}
    </#if>
}
<#-- @formatter:on -->