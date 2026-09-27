<#--
 # Writes the armor's animation-state value onto the item's CUSTOM_DATA. The renderer
 # reads this back directly every frame (see armor.java.ftl's stateController), so no
 # tick-driven sync factory is needed here unlike the older geckoAnim procedure pulse.
-->
<#include "mcitems.ftl">
if (${mappedMCItemToItem(input$item)} instanceof ${((field$name)?replace("CUSTOM:", ""))?replace("_", "")}Item armor && armor instanceof GeoItem) {
	CustomData.update(DataComponents.CUSTOM_DATA, ${mappedMCItemToItemStackCode(input$item, 1)}, tag -> tag.putInt("GeckoLibArmorState", (int) (${input$state})));
}
