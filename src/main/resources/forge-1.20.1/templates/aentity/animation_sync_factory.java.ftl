package ${package}.init;

import net.minecraftforge.api.distmarker.Dist;

<#-- Client-only: only clients play animations. In singleplayer this also runs for the
     integrated server's entities, since Dist.CLIENT is the physical side. -->
@Mod.EventBusSubscriber(value = Dist.CLIENT)
public class EntityAnimationFactory {

	@SubscribeEvent
	public static void onEntityTick(LivingEvent.LivingTickEvent event) {
	if (event != null && event.getEntity() != null) {
	<#list animatedentitys as syncable>
	if (event.getEntity() instanceof ${syncable.getModElement().getName()}Entity syncable) {
			syncable.applySyncedProcedureAnimations();
		}
	</#list>
		}
	}

}