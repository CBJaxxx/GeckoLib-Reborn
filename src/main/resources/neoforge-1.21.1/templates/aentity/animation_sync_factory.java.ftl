package ${package}.init;

import net.neoforged.api.distmarker.Dist;

<#-- Client-only: only clients play animations. In singleplayer this also runs for the
     integrated server's entities, since Dist.CLIENT is the physical side. -->
@EventBusSubscriber(value = Dist.CLIENT)
public class EntityAnimationFactory {

	@SubscribeEvent
	public static void onEntityTick(EntityTickEvent.Pre event) {
	if (event != null && event.getEntity() != null) {
	<#list animatedentitys as syncable>
	if (event.getEntity() instanceof ${syncable.getModElement().getName()}Entity syncable) {
			syncable.applySyncedProcedureAnimations();
		syncable.applySyncedControllerAnimations();
		}
	</#list>
		}
	}

}
