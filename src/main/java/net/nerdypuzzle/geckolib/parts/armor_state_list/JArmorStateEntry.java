package net.nerdypuzzle.geckolib.parts.armor_state_list;

import net.mcreator.ui.MCreator;
import net.mcreator.ui.component.entries.JSimpleListEntry;
import net.mcreator.ui.help.IHelpContext;
import net.mcreator.ui.init.L10N;
import net.mcreator.ui.validation.ValidationResult;
import net.mcreator.ui.validation.Validator;
import net.mcreator.ui.validation.component.VTextField;
import net.nerdypuzzle.geckolib.element.types.AnimatedArmor;

import javax.swing.*;
import java.util.List;

/** One row of the animation-state mapping table: a state value plus the animation to hold for it. */
public class JArmorStateEntry extends JSimpleListEntry<AnimatedArmor.AnimationStateEntry> {

    private final JSpinner state = new JSpinner(new SpinnerNumberModel(0, 0, Integer.MAX_VALUE, 1));
    private final VTextField animation = new VTextField(18);

    public JArmorStateEntry(MCreator mcreator, IHelpContext gui, JPanel parent,
            List<JArmorStateEntry> entryList) {
        super(parent, entryList);

        animation.setValidator(new Validator() {
            @Override public ValidationResult validate() {
                if (animation.getText() == null || animation.getText().isBlank())
                    return new ValidationResult(ValidationResult.Type.ERROR,
                            L10N.t("elementgui.animatedarmor.animation_state_error_empty"));
                return ValidationResult.PASSED;
            }
        });
        animation.enableRealtimeValidation();

        this.line.add(L10N.label("elementgui.animatedarmor.animation_state_value"));
        this.line.add(state);
        this.line.add(L10N.label("elementgui.animatedarmor.animation_state_animation"));
        this.line.add(animation);
    }

    @Override protected void setEntryEnabled(boolean enabled) {
        state.setEnabled(enabled);
        animation.setEnabled(enabled);
    }

    @Override public AnimatedArmor.AnimationStateEntry getEntry() {
        AnimatedArmor.AnimationStateEntry entry = new AnimatedArmor.AnimationStateEntry();
        entry.state = (Integer) state.getValue();
        entry.animation = animation.getText().trim();
        return entry;
    }

    @Override public void setEntry(AnimatedArmor.AnimationStateEntry entry) {
        state.setValue(entry.state);
        animation.setText(entry.animation == null ? "" : entry.animation);
    }
}
