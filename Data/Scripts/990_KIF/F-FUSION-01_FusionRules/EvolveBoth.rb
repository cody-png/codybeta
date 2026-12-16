#===============================================================================
# F-FUSION-01 - Evolve both halves at once (player request, 2026-12-15)
# When both halves of a fusion can evolve on the same level-up, PIF asks
# Evolve head / Evolve body / Don't evolve (014_Pokemon/001_Pokemon.rb:1341),
# so the other half waits for the next level-up. PIF's own "Evolve both!"
# choice is commented out there; this puts it back as the first choice: one
# evolution scene into the fusion of both evolved species. Cancel = Don't evolve.
#===============================================================================
module KIFEvolveBoth
  def prompt_evolution_choice(body_evolution, head_evolution)
    body = @species_data.body_pokemon
    head = @species_data.head_pokemon
    choices = [_INTL("Evolve both!"), _INTL("Evolve head!"), _INTL("Evolve body!"), _INTL("Don't evolve")]
    choice = pbMessage(_INTL("\\f[{2}]Both halves of {1} are ready to evolve!", self.name, self.id_number), choices, 4)
    case choice
    when 0 then return getFusionSpecies(body_evolution, head_evolution)
    when 1 then return getFusionSpecies(body, head_evolution)
    when 2 then return getFusionSpecies(body_evolution, head)
    end
    return nil
  end
end

Pokemon.prepend(KIFEvolveBoth) unless Pokemon < KIFEvolveBoth
