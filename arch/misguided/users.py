from decman.extras.users import Group, User, UserManager

from misguided.settings import HOME, USER


def users() -> UserManager:
    manager = UserManager()
    manager.add_group(Group("i2c", system=True))  # Denial's DDC monitor brightness
    manager.add_group(Group("adbusers", system=True))
    # The password is set by install.sh and never stored here.
    manager.add_user(
        User(
            username=USER,
            home=HOME,
            shell="/usr/bin/zsh",
            groups=("wheel", "video", "render", "input", "i2c", "kvm", "adbusers"),
        )
    )
    return manager
