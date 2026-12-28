class_name Breath
extends RefCounted
## Saklananın nefesi. Host her saklanan için bir tane yürütür ve kararı ona göre verir;
## saklananın kendi makinesi de göstergesi için kendininkini yürütür.

var air := 1.0
var holding := false
## Nefesi yetmedi, soluk soluğa: ciğeri biraz dolmadan yeniden tutamaz.
var winded := false

## wants: tutmak istiyor. Bu adımda nefesi bittiyse true.
func tick(delta: float, wants: bool) -> bool:
	if air >= InteractTuning.BREATH_RECOVERED:
		winded = false
	holding = wants and not winded
	air = clampf(air - delta / InteractTuning.BREATH_HOLD if holding else air + delta / InteractTuning.BREATH_REFILL, 0.0, 1.0)
	if not holding or air > 0.0:
		return false
	holding = false
	winded = true
	return true
