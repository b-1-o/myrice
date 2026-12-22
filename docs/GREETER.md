# MyRice greetd Greeter

The greeter is a separate, small login client. It is not part of the logged-in Quickshell process.

## Visual requirements

- Current local wallpaper fills the screen; never commit the user's wallpaper.
- No avatar.
- Login form precisely centered: account name, masked password field and compact icon-only submit control.
- No greeting-clock capsule at the top.
- Bottom row contains exactly three compact monochrome icon-only controls, without labels:
  1. UEFI / firmware setup
  2. Restart
  3. Power off
- Reuse the same neutral smoked-glass material and compositor blur as the top bar and Control Center.
- Legible opacity, quiet borders, minimal motion, no red destructive styling, no cyan/green or gold accents, no emoji.

## Authentication requirements

- Use greetd IPC and the real PAM conversation; never compare passwords in a shell script.
- Keep secrets masked and out of logs; clear the password after submission.
- Run authentication off the UI thread.
- Handle PAM info/error messages, retries, authentication failure, greetd disconnects and session startup failure.
- Start the actual Hyprland session with the required Wayland environment.

## Reuse and migration safety

The previous RubyRice source archive contains a Rust GTK4 + GTK4 Layer Shell greeter and greetd IPC authentication implementation. Reuse and audit that code rather than inventing a new authentication protocol.

Do not enable greetd or replace the current login manager until real authentication, PAM conversation, session launch, failure handling and TTY recovery have been tested on a separate VT. Keep the current login route and a TTY fallback throughout development.
