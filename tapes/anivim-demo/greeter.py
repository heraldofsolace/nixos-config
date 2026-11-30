from dataclasses import dataclass


@dataclass
class Greeter:
    """Builds greetings for people (and editors)."""

    name: str
    excited: bool = False

    def greet(self) -> str:
        suffix = "!" if self.excited else "."
        return f"Hello, {self.name}{suffix}"


def main() -> None:
    greeter = Greeter("anivim", excited=True)
    print(greeter.greet())
    # TODO: read the name from argv


if __name__ == "__main__":
    main()
