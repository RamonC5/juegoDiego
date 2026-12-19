# Generación raster de Tuti

Herramienta integrada ImageGen. Referencia de acabado y luz:
`game/assets/textures/characters/diego/idle_v001.png`; no se usa el niño
como identidad, no es una fotografía y no se solicita recrear a alguien real.

## Prompt

> Use case: stylized-concept. A consistent four-pose gameplay sprite atlas for a brand new original fictional character, kindly grandmother Tuti, a retired trail keeper in the same bright painterly 2D platform adventure. The input is STYLE AND LIGHTING reference only; do not render the boy. Scene: no setting, fully genuine alpha. Subject in all four cells: the same short sturdy older woman with warm tan skin, soft wrinkles, gently silver hair in a low neatly braided bun, moss-teal quilted short vest, warm light linen sleeves, rust-red scarf, brown walking boots, beige long straight skirt with practical side slit allowing walking. Warm capable expression, not frail; minute brass detail. Original character design, not based on a real person. Layout: fixed 2 by 2 square regular grid with generous clear gutters; one fully isolated head-to-toe character in each equal quarter, same body proportions, scale, details, lighting, camera and foot baseline; no labels. Facing right in side/3-quarter profile like source. Top left quiet relaxed standing, hands relaxed with grounded boots; top right taking a walking step right, near leg forward and far leg back, opposed natural arm motion; bottom left next walking step right, near leg back and far leg forward, opposed natural arm motion; bottom right warmly leaning slightly forward extending the arms for a reunion hug toward a child just outside the image, both hands clear. Frame the figures in each quarter independently with generous transparent padding at every edge. Game-quality brushed textured cloth and boots with sculptural shading and warm top-left rim light like reference; crisp alpha edges. No flat vector, no thick comic lines, no logos, no text, no props, no falling shadow outside the body, no base, no ground, no frame separators. Output true transparency.

Se empaquetaron las cuatro poses en celdas idénticas con fondo transparente.
Una máscara de componentes de alfa quitó motas desconectadas del borde, sin
alterar prendas, facciones o miembros. El archivo de juego sigue en RGBA.

## Revisión v002

Ilustración raster original: pelo plateado suelto, gafas ligeras y vestuario de guardiana. Mantener el estilo pictórico y las cuatro poses preexistentes (reposo, dos apoyos de marcha y reencuentro), fondo transparente y punto de apoyo estable. No se distribuye ningún archivo de referencia.
