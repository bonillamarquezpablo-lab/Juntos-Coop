## 0.8.17 Android — Contacto, audio y estado de impacto

- La captura de contacto consulta el mundo solo en la transición a apoyo y conserva posición y normal; no se añade un raycast cada fotograma.
- La orientación local de tobillo se calcula a partir de la normal de soporte convertida al espacio de VisualRoot, evitando duplicar la inclinación que ya aplica el cuerpo.
- HumanoidLocomotion.footstep emite una transición por apoyo. AudioManager genera dos WAV cortos una sola vez y reutiliza streams; cada paso crea un emisor 3D efímero con atenuación por distancia.
- hit_reaction_weight y hit_reaction_side se replican a 30 Hz como capa aditiva. El estado animation_state sigue describiendo Jump/Fall/Walk/Run; ya no se usa Hit para reemplazar esos estados.
- Riesgos: los emisores 3D añaden nodos breves por pisada y la normal se lee en raycasts de contacto. CI verifica que se generen, pero mezcla, audibilidad, CPU y temperatura necesitan prueba en Android físico.

