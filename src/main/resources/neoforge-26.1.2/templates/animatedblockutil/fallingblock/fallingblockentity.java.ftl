<#-- @formatter:off -->
package ${package}.block.entity;

import net.minecraft.core.BlockPos;
import net.minecraft.core.registries.Registries;
import net.minecraft.nbt.CompoundTag;
import net.minecraft.nbt.NbtUtils;
import net.minecraft.resources.Identifier;
import net.minecraft.resources.ResourceKey;
import net.minecraft.server.level.ServerLevel;
import net.minecraft.util.ProblemReporter;
import net.minecraft.world.Clearable;
import net.minecraft.world.entity.EntityType;
import net.minecraft.world.entity.MobCategory;
import net.minecraft.world.entity.item.FallingBlockEntity;
import net.minecraft.world.level.Level;
import net.minecraft.world.level.block.EntityBlock;
import net.minecraft.world.level.block.entity.BlockEntity;
import net.minecraft.world.level.block.state.BlockState;
import net.minecraft.world.level.block.state.properties.BlockStateProperties;
import net.minecraft.world.level.block.state.properties.IntegerProperty;
import net.minecraft.world.level.storage.TagValueInput;
import net.minecraft.world.phys.Vec3;
import net.neoforged.bus.api.SubscribeEvent;
import net.neoforged.fml.common.EventBusSubscriber;
import net.neoforged.neoforge.registries.RegisterEvent;

import ${package}.${JavaModName};

import javax.annotation.Nullable;

<#-- Vanilla FallingBlockEntity with its own entity type, so it can get its own renderer:
     vanilla's FallingBlockRenderer only draws RenderShape.MODEL blocks, and animated blocks
     are INVISIBLE (drawn by their GeckoLib block entity renderer instead). Physics, landing,
     restoring block entity data on land and dropping as an item are all vanilla behaviour. -->
@EventBusSubscriber
public class AnimatedFallingBlockEntity extends FallingBlockEntity {
	public static EntityType<AnimatedFallingBlockEntity> TYPE;

	@Nullable
	private BlockEntity renderBlockEntity;

	public AnimatedFallingBlockEntity(EntityType<? extends AnimatedFallingBlockEntity> type, Level level) {
		super(type, level);
	}

	@SubscribeEvent
	public static void registerEntityType(RegisterEvent event) {
		event.register(Registries.ENTITY_TYPE, helper -> {
			ResourceKey<EntityType<?>> key = ResourceKey.create(Registries.ENTITY_TYPE, Identifier.fromNamespaceAndPath(${JavaModName}.MODID, "animated_falling_block"));
			TYPE = EntityType.Builder.<AnimatedFallingBlockEntity>of(AnimatedFallingBlockEntity::new, MobCategory.MISC)
					.noLootTable().sized(0.98f, 0.98f).clientTrackingRange(10).updateInterval(20).build(key);
			helper.register(key, TYPE);
		});
	}

	<#-- Same as FallingBlockEntity.fall(), which can't be reused because it always creates the
	     vanilla entity type. The block state is private in FallingBlockEntity, so it (and the
	     block entity data restored on landing) goes in through the entity's own save data. -->
	public static void fall(ServerLevel level, BlockPos pos, BlockState state) {
		BlockState fallingState = state.hasProperty(BlockStateProperties.WATERLOGGED) ? state.setValue(BlockStateProperties.WATERLOGGED, false) : state;
		CompoundTag data = new CompoundTag();
		data.put("BlockState", NbtUtils.writeBlockState(fallingState));
		BlockEntity blockEntity = level.getBlockEntity(pos);
		if (blockEntity != null) {
			data.put("TileEntityData", blockEntity.saveWithoutMetadata(level.registryAccess()));
			<#-- Otherwise removing the block below spills its inventory, duplicating it on landing -->
			if (blockEntity instanceof Clearable clearable)
				clearable.clearContent();
		}

		AnimatedFallingBlockEntity entity = new AnimatedFallingBlockEntity(TYPE, level);
		entity.readAdditionalSaveData(TagValueInput.create(ProblemReporter.DISCARDING, level.registryAccess(), data));
		entity.blocksBuilding = true;
		entity.setPos(pos.getX() + 0.5, pos.getY(), pos.getZ() + 0.5);
		entity.setDeltaMovement(Vec3.ZERO);
		entity.xo = entity.getX();
		entity.yo = entity.getY();
		entity.zo = entity.getZ();
		entity.setStartPos(entity.blockPosition());
		level.setBlock(pos, state.getFluidState().createLegacyBlock(), 3);
		level.addFreshEntity(entity);
	}

	<#-- Client only: a detached block entity that is never added to the level, used just to draw
	     the block's GeckoLib model while it falls. Its animation property is reset because the
	     procedure animation controller writes the state back to the level once an animation
	     finishes, which would place a ghost block at this position on the client. -->
	@Nullable
	public BlockEntity getRenderBlockEntity() {
		if (this.renderBlockEntity == null && this.getBlockState().getBlock() instanceof EntityBlock entityBlock) {
			BlockState displayState = this.getBlockState();
			if (displayState.getBlock().getStateDefinition().getProperty("animation") instanceof IntegerProperty animationProperty)
				displayState = displayState.setValue(animationProperty, 0);
			this.renderBlockEntity = entityBlock.newBlockEntity(this.getStartPos(), displayState);
			if (this.renderBlockEntity != null)
				this.renderBlockEntity.setLevel(this.level());
		}
		return this.renderBlockEntity;
	}
}
<#-- @formatter:on -->
