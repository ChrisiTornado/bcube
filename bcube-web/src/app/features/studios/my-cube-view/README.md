# My Cube: lighting setting

Musicians set the brightness and colour temperature of their cube once; later the profile should be applied when they
walk in. The profile is stored by user-service (`/api/users/me/light-profile`, same in web and app), and every
change is kept in `light_profile_changes` for the recommendations. Nothing is sent to a studio yet.

## Layout

| File | Content |
|---|---|
| `light-profile.ts` | Model, ranges (`LIGHT_LIMITS`), Govee command mapping, Kelvin-to-RGB approximation |
| `light-profile.service.ts` | HTTP to user-service: rules (ranges), load, save |
| `my-cube-view.component.*` | Route `/my-cube`: preview, sliders, save, suggestion banner |

To see the suggestion banner: `/my-cube?suggestion=1` (mock values).

## Hardware: Govee WiFi LED strip, 5 m

Model: **H6159** (confirmed). Taken 1:1 from the
[Govee Developer API Reference](https://govee-public.s3.amazonaws.com/developer-docs/GoveeDeveloperAPIReference.pdf):

| Command | Values |
|---|---|
| `turn` | `on`, `off` |
| `brightness` | 0-100 (0 turns the strip off) |
| `color` | `r`, `g`, `b`, each 0-255 |
| `colorTem` | 2000-9000 K |

Limits: 10 control requests per minute and device, 10,000 requests per day per account. `toGoveeCommands()` builds the
commands; nothing sends them yet. The API key must stay in the backend, never in the frontend.

**Prepared in the UI without any interface:** scenes. The reference above lists no command for them, and their names and
colours are placeholders. Music, DIY and an on/off switch were deliberately left out; brightness 0 still turns the strip off.

## Preview (`studio-preview.component.*`)

Interim decision until separate renders exist: the LED lines of `assets/images/interior_2.jpg` are traced as SVG paths.
The room stays dim and neutral; only the lines and their surroundings take the strip's colour. The strip's length is
variable, so all visible LED lines belong to it. Scenes are animated slowly, and not at all with reduced motion. No extra dependency.

**Better:** render two images with the same camera, the room without the strip and the strip's light alone. They
replace the traced paths and the component's inputs stay the same. A 3D digital twin remains the long-term goal.

The sliders are native `<input type="range">`: keyboard and screen reader support is built in, and range and step size
come straight from `LIGHT_LIMITS`. Colour mode uses the native colour picker.

## Open points

**Hardware**
- Which interface could drive scenes? Check Govee's newer platform API for the H6159.
- How long is the strip in the end, and is it one H6159 or several devices?
- Govee also documents a newer platform API; check which one the account's key and this strip work with.
- The strip mixes white from RGB, so its white will differ from the preview and from studio lighting.
- Does the control page in the studio use the same ranges and step size?

**Backend**
- API and data model for profiles (per user, or per user and cube).
- Who applies the profile, and when? Likely: when the lock opens or when the booking starts.
- What happens after the booking ends, and what if no profile is saved?
- Where does the suggestion come from, and is a rejection remembered?

**Frontend**
- The tab only appears if there is exactly one cube. With several, a selection is needed.
- Guests see the tab and the preview, saving requires signing in. Is that intended?
- The preview is not calibrated. Compare with the real cube and adjust opacity or the brightness curve.

**For the digital twin**
- Is there a 3D model behind the renderings, and can it be exported as glTF?
- Set a budget for load time and performance on mid-range phones.
- Add `three` only then, and lazy-load it on this route only.
