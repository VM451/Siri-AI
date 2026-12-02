enum MarkdownTestContent {
    static let formattingAnswer = """
    Here is the formatting capability test demonstrating the requested styles.

    # Heading 1

    ## Heading 2

    ### HEADING 3

    This sentence showcases **bold**, *italic*, ***bold italic***, ~~strikethrough~~, and `inline code` formatting.

    - Bullet item
      - Nested sub-bullet

    1. First numbered item
    2. Second numbered item

    - Checked task
    - Unchecked task

    | FRUIT | COLOR | TASTE |
    | --- | --- | --- |
    | **Apple** | Red | Sweet |
    | **Banana** | Yellow | Soft |
    | **Cherry** | Red | Tart |

    ```python
    def greet():
        return "Hello, world!"
    ```

    > This is a blockquote.

    ---

    $$
    x = \\frac{-b \\pm \\sqrt{b^2 - 4ac}}{2a}
    $$

    *E = mc²*

    [Apple Website](https://www.apple.com)

    ```mermaid
    A --> B
    ```

    ```json
    {
      "key1": "value1",
      "key2": "value2"
    }
    ```
    """
}
