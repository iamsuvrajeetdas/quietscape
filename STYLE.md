# The family style

Every wallpaper has its own scene, colors and mood. All are painted scenes in square pixels, with 24 to 96 colors, and built the same way, so they look like one set. The model is Amazon Vivid. A name is the place plus the word Vivid.

Only one thing moves, and it moves gently. The top bar scene is the one exception.

## The feeling

A quiet night, seen from far away. Very little moves, and it moves slowly. The top bar tells one small joke.

## The view

You stand in a high place and look down, as from the tree in the Amazon. This is the first thing to decide. Only when the sky is the subject do you look up, as in Park Street. Only when the ground is one large pattern do you look straight down, as in Paddy Fields.

- Choose a real spot to stand: a tree, a peak, the wall of a fort, the crest of a dune. Show its edge close to you.
- The horizon sits in the upper quarter of the picture, or above it when the ground is the subject.
- One long line leads down and away: a river, a row of terraces, a crest.
- Things get smaller with distance in true perspective. `Style/Land.swift` does this: give it a `Camera` and the height of the land.
- Evening or night suits the style best. On average it should be less than half as bright as white.

### The angles in use

| Wallpaper | Where you stand | Looking down by | Turned | Horizon, from the bottom |
|---|---|---|---|---|
| Amazon Vivid | The top of a tall tree | Almost level, the river runs away from you | No | 53% |
| Snow Vivid | 290 m up, on the side of a peak | 15 degrees | 29 degrees to the right | 76% |
| Jodhpur Vivid | 112 m up, on the wall of the fort | 17 degrees | No | 80% |
| Desert Vivid | 245 m up, on the crest of a dune | 18 degrees | 17 degrees to the right | 84% |
| Rice Terraces Vivid | 210 m up, at the edge of the valley | 29 degrees | No | Above the picture |
| Park Street Vivid | On the road | 38 degrees up | No | Below the picture |
| Paddy Fields Vivid | In the air, 130 m up | 90 degrees | 7 degrees | None |

Between 15 and 30 degrees is the range that worked. A slight turn makes the long line run across the picture instead of straight away from you.

## The rules

A painted scene in square pixels, such as a coast, a forest or a village, at one time of day. Never copy a picture, a building or a layout from someone else's work.

| Part | Rule |
|---|---|
| Pixels | Square, 3 points wide on a MacBook. A display gets roughly 300 to 450 rows of them. No blur and no smooth edges. |
| Colors | Each material has its own list of 3 to 13 shades. Two neighbors are mixed in a fixed pattern of pixels, never blended. 24 to 96 colors in total. |
| Light | One light source, with a glowing sky. Shadows turn blue or violet, never gray. |
| Depth | Far things are pale and take the color of the sky. Near things are dark and rich. |
| Frame | Something dark and close at the edges, such as leaves, rock or a cave mouth. It shows where you are. Paddy Fields has none, because nothing is close to you in the air. |
| Landmark | One small thing to find, such as a hut with lit windows. |
| Motion | One material moves by color cycling: 1 to 25% of the picture, less than a third of that part at once, and one shade at a time. |
| Top bar | A line drawing in chalk white, 1.5 points thick, with the raspberry accent and one more color in small places. It plays for 5 to 8 seconds out of every 30. |

The app measures the pixels, the number of colors, the movement and the dark near edge. The rest is checked by eye.

### Color cycling

Old games moved water without redrawing it. Each pixel stores a number instead of a color, and the number points to a list of colors. Move the colors along the list, and the water seems to flow while every pixel stands still.

- **The order of the colors makes the movement.** Neighbors in the list must look alike. In a random order the picture flickers.
- **Each pixel starts at its own place in the cycle.** Waves come from where those places are, so they are part of the drawing. If all pixels start together, the whole surface blinks.
- **Mix only neighboring shades** in something that moves.
- It suits water, rain, snow, fire, smoke, fog and northern lights. It cannot move an object across the screen.
- **Wind over a large field** needs few moving pixels. In Paddy Fields only small tufts change, each to a lighter shade of its own field, and the still rice between them carries the wave.

`Style/Vivid.swift` does this. It makes the ten steps once, only for the rectangle that moves. Measured on 24 Dec 2026 on a MacBook Air M4, with the same water in every test:

| Way to move the water | Energy of the app | Memory of the test program |
|---|---|---|
| Nothing moves | 0.2 mW | 20 MB |
| Ten ready steps, only the moving rows (used) | 0.25 mW | 24 MB |
| Ten ready steps of the whole picture | 0.2 to 0.3 mW | 36 MB |
| Recolor the pixels at every step | about 4 mW | 21 MB |
| Apple's pictures with a color list | about 13 mW | 24 MB |
| Color list on the graphics chip | 0.7 to 1.9 mW, on a busier Mac | 75 MB |

## The layers

Every scene is stacked from back to front. Fill in this table before you draw anything. Leave out what the scene does not need, and say so.

| Layer | What it does | Example |
|---|---|---|
| View | Where you stand and how far you look down. Choose it first, it places all other layers | The side of a peak above the valley |
| Ground | A glowing sky | The last light over the river |
| Sky | Calm, almost empty | Stars, thin clouds |
| Far | Small, pale and in the color of the sky | Snowy hills under the last light |
| Middle | The main thing, with the long line that leads away | The river, the terraces, the dunes |
| Moving part | One material that moves, and nothing else | Water, falling snow, blowing sand |
| Small find | One thing to discover, often with a warm light | A monastery, a camp with a fire |
| Near | The dark edge of the place you stand on | Leaves of your own tree, the wall of the fort |
| Top bar | The joke | A cloud and an umbrella |

### When you look up

The sky is then the middle of the picture, and the layers move:

| Layer | Looking down | Looking up, as in Park Street |
|---|---|---|
| Middle | The land with its long line | The moon, large and in the center |
| Far | Hills under the sky | What stands at the end of the street, low in the picture: the arch with its fir trees |
| Moving part | Water, snow, sand | The lights. The net of small ones crosses the whole sky and gets denser towards the end of the street |
| Near | The edge you stand on | Tree crowns on both sides and dark leaves along the bottom |

- Trees, arch and strings follow the camera. Signs that hang or stand, such as bells, stars and light trees, face the viewer, or the steep angle squashes them.
- Keep the moon free. Only one wire crosses it, and the white owl sits beside it, because white on white disappears.
- Give each kind of light its own shape. A string is a row of dots, a sign is an unbroken line with dots inside.

### When you look straight down

There is no sky, horizon, far or near layer. The pattern of the ground takes their place, as in Paddy Fields:

- **Ground:** large plain shapes with thin lines between them, turned a little and never ruler-straight.
- **Moving part:** wind that crosses the lines, so the whole picture belongs together.
- **Small find:** the only thing in its color, in the middle, with a line that leads to it. It may be up to twice its real size, or nobody can tell what it is.

## What makes each one different

Fill in this card first. It is the whole design.

| Question | Snow Vivid | Amazon Vivid | Rice Terraces Vivid | Jodhpur Vivid | Desert Vivid | Park Street Vivid | Paddy Fields Vivid |
|---|---|---|---|---|---|---|---|
| Mood, in one line | Evening snow over Bir, seen from Billing | The rain has just stopped, and the forest steams | Evening light on a valley of flooded fields | Lamps come on in the blue city below the fort | Wind over the great dunes at eight in the evening | Christmas lights and the biggest moon of the year | Wind over the rice, and one small tiger |
| Where do you stand? | On the side of the peak above the valley | In the top of a tall tree | At the top edge of the valley, looking steeply down | On the wall of the fort, next to an old cannon | On the crest of a high dune | On Park Street in Kolkata, looking up | In the air above the fields, looking straight down |
| Time of day | Evening, with a thin warm strip behind the hills | Daylight, with a pale gap in the sky over the river | Evening after rain, almost without sky | Just after sunset | Eight in the evening, with stars, a young moon and the last glow | 11 at night, under a full moon | Soft daylight, a third as bright as white |
| Shades | Sky 11, snow 9, 7 and 5 from near to far, flakes 8, needles 4, 3 and 3, walls 4, glow 4, water 3, red 3, gold 3, lamps 3, five flag colors | Sky 11, river 10, clouds 6, leaves 8, 7, 6, 5 and 4 from near to far, wood 5, front frame 6, roof 4, lamps 3 | Sky 11, water 10, grass 8, 6 and 5 from near to far, front frame 6, ripe rice 5, roofs 5, lamps 3 | Sky 11, blue walls 7, far walls 5, stone 7, water 7, front frame 6, white walls 5, far palace 5, lamps 3 | Sky 10, sand 10, blown sand 8, far dunes 5, tents and camels 4, lamps 3, stars 3 | Sky 10, warm glow 7, clouds 6, moon 6, leaves 8, lit leaves 4, front frame 5, bulbs 3 for each of four colors | Five crops with 6 each, water 6, earth 5, tiger 6 |
| Which material moves? | The snow. Flakes pass still pixels, a few at each step | The river | The water in the fields | The lake | The blown sand. Wisps pass still pixels, always to the right | The lights. Each one breathes within its own color, and the light runs along the string | The rice. Waves of wind cross all fields |
| What frames it? | Firs on both sides, a dark slope below | The big leaves of your own tree in both corners | Banana leaves in the corners, dark grass below | The dark wall of the fort | The dark crest at your feet | Street trees on both sides, dark leaves below | Nothing, the fields run on |
| What is the small thing to find? | A monastery with a golden roof | One house on stilts with its lamp on | A village on a round hill, with its lamps on | A clock tower, and a palace on the far hill | Two tents, a fire and three camels | A white owl on a wire next to the moon | A tiger, with the trail it left in the rice |
| What is the character doing? | No character | No character | No character | No character | No character | No character | No character |
| What is the joke in the top bar? | A snowman sneezes off his nose, and the next time his hat | A toucan steals a sloth's berry, and brings one back the next time | A frog misses a firefly, and the firefly sits on its head | A gust lifts a kite flyer off the roof, and the next time a crow sits down on the string | A man pulls a stubborn camel and falls, and the next time it takes his turban | The lights go out when a man jumps for joy, and the next time they only come on behind his back | A farmer pulls a weed that is the tail of a tiger, and the next time the tail borrows his hat |

## From an idea to a card

1. **Find the one thing that moves.** Rain, waves, leaves, traffic lights. If the idea has several, keep the one you would miss most.
2. **Choose the time of day.** It decides the sky, and the sky decides every other color.
3. **Keep to one family of colors.** One small warm part may stand out.
4. **Build it from a few big, soft shapes** and one long line that leads the eye.
5. **Write the joke as "someone does something, and it goes wrong".**
6. **For a real place, look at footage of it first.** Write down the three or four shapes that people know it by, and draw those. Never copy a frame.

A simple request, such as "rain", gets the full card. Fill the gaps yourself.

A complex request, such as "a busy harbor city with ships, seagulls and fireworks", gets the same card and no extra rules. One thing moves. The rest becomes the outline, the character's job or the joke. Say which part of the idea went where, so nothing disappears without a word.
