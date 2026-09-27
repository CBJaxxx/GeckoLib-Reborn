package net.nerdypuzzle.geckolib.parts.armor_state_list;

import net.mcreator.ui.MCreator;
import net.mcreator.ui.component.entries.JSimpleEntriesList;
import net.mcreator.ui.help.IHelpContext;
import net.mcreator.ui.init.L10N;
import net.mcreator.ui.laf.themes.Theme;
import net.nerdypuzzle.geckolib.element.types.AnimatedArmor;

import javax.swing.*;
import java.util.List;

/**
 * Editor for the armor's animation-state mapping table: an integer state value
 * (written by the "Set GeckoLib armor animation state" procedure into the item's
 * own {@link AnimatedArmor#ANIMATION_STATE_KEY} tag) mapped to the animation the
 * renderer should hold while that state is active.
 */
public class JArmorStateList extends JSimpleEntriesList<JArmorStateEntry, AnimatedArmor.AnimationStateEntry> {

    public JArmorStateList(MCreator mcreator, IHelpContext gui) {
        super(mcreator, gui, true);
        this.add.setText(L10N.t("elementgui.animatedarmor.add_animation_state"));
        this.setBorder(BorderFactory.createTitledBorder(
                BorderFactory.createLineBorder(Theme.current().getForegroundColor(), 1),
                L10N.t("elementgui.animatedarmor.animation_states_boarder"), 0, 0,
                this.getFont().deriveFont(12.0F), Theme.current().getForegroundColor()));
    }

    @Override protected JArmorStateEntry newEntry(JPanel parent, List<JArmorStateEntry> entryList,
            boolean userAction) {
        return new JArmorStateEntry(this.mcreator, this.gui, parent, entryList);
    }
}
