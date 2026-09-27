package ${package}.init;

<#-- Used to relay the geckoAnim tag into a shared Item-instance field once per player tick,
     but that field is shared by every wearer of the same armor piece (Items are singletons),
     so two players triggering different animations on the same helmet would stomp on each
     other's state. armor.java.ftl's procedurePredicate now reads the geckoAnim tag straight
     off the rendered ItemStack instead, so nothing needs relaying here anymore. -->
public class ArmorAnimationFactory {
}
