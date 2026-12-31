<#if data.spawnEggTexture?has_content>
{
  "parent": "item/generated",
  "textures": {
    "layer0": "${data.spawnEggTexture.format("%s:item/%s")}"
  }
}
<#else>
{
  "parent": "item/generated",
  "textures": {
    "layer0": "${modid}:item/${registryname}_spawn_egg_generated"
  }
}
</#if>
