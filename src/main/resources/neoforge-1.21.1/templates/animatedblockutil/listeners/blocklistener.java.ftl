package ${package}.block.listener;

@EventBusSubscriber(modid = ${JavaModName}.MODID, value = Dist.CLIENT, bus = EventBusSubscriber.Bus.MOD)
public class ClientListener {

	@OnlyIn(Dist.CLIENT)
	@SubscribeEvent
	public static void registerRenderers(EntityRenderersEvent.RegisterRenderers event) {
		<#list animatedblocks as ablock>
			event.registerBlockEntityRenderer((BlockEntityType<${ablock.getModElement().getName()}TileEntity>)${JavaModName}BlockEntities.${ablock.getModElement().getRegistryNameUpper()}.get(), context -> new ${ablock.getModElement().getName()}TileRenderer());
		</#list>
		<#if animatedblocks?filter(ablock -> ablock.hasGravity)?size != 0>
		event.registerEntityRenderer(${package}.block.entity.AnimatedFallingBlockEntity.TYPE, ${package}.block.renderer.AnimatedFallingBlockRenderer::new);
		</#if>
	}

	<#if animatedblocks?filter(ablock -> ablock.tintType != "No tint")?size != 0>
	@SubscribeEvent
	public static void registerBlockColors(RegisterColorHandlersEvent.Block event) {
		<#list animatedblocks?filter(ablock -> ablock.tintType != "No tint") as ablock>
		${package}.block.${ablock.getModElement().getName()}Block.blockColorLoad(event);
		</#list>
	}
	</#if>

	<#if animatedblocks?filter(ablock -> ablock.tintType != "No tint" && ablock.isItemTinted)?size != 0>
	<#-- For items shown as a flat icon; animated ones are tinted by their renderer -->
	@SubscribeEvent
	public static void registerItemColors(RegisterColorHandlersEvent.Item event) {
		<#list animatedblocks?filter(ablock -> ablock.tintType != "No tint" && ablock.isItemTinted) as ablock>
		event.register((stack, index) -> 0xFF000000 | event.getBlockColors().getColor(${JavaModName}Blocks.${ablock.getModElement().getRegistryNameUpper()}.get().defaultBlockState(), null, null, index),
				${JavaModName}Blocks.${ablock.getModElement().getRegistryNameUpper()}.get());
		</#list>
	}
	</#if>

}