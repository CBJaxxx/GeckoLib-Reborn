package ${package}.init;

import net.neoforged.api.distmarker.Dist;
import net.neoforged.bus.api.SubscribeEvent;
import net.neoforged.fml.common.EventBusSubscriber;
import net.neoforged.neoforge.event.tick.EntityTickEvent;

<#list animatedentitys as syncable>
import ${package}.entity.${syncable.getModElement().getName()}Entity;
</#list>

<#-- Client-only: only clients play animations. In singleplayer this also runs for the
     integrated server's entities, since Dist.CLIENT is the physical side. -->
@EventBusSubscriber(value = Dist.CLIENT)
public class EntityAnimationFactory {

	@SubscribeEvent
	public static void onEntityTick(EntityTickEvent.Pre event) {
		if (event == null || event.getEntity() == null)
			return;

		<#list animatedentitys as syncable>
		if (event.getEntity() instanceof ${syncable.getModElement().getName()}Entity syncable) {
			syncable.applySyncedProcedureAnimations();
			syncable.applySyncedControllerAnimations();
		}
		</#list>
	}
}
