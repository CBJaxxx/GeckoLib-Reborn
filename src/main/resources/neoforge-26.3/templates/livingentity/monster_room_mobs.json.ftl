<#-- Replaces MCreator's template of the same name, which only knows living entities. Both element
     types write this file, so both have to write all of it. -->
<#assign mobs = w.getGElementsOfType("livingentity")?filter(e -> e.spawnInDungeons)
		+ w.getGElementsOfType("animatedentity")?filter(e -> e.spawnInDungeons)>
{
  "values": {
    <#list mobs as mob>
    "${modid}:${mob.getModElement().getRegistryName()}": {
      "weight": 100
    }<#sep>,
    </#list>
  }
}
