## Contributing to `squares`
Anyone is welcome to contribute to this project, and I would definitely appreciate the help :)

### AI Usage

It's totally fine to use LLMs to help write code. However, you are responsible for the quality of the code; you should understand what you're submitting, and be able to explain the logic. The AI is a tool, not a replacement for your brain. Also, make sure your LLM respects `AGENTS.md`. I think all of them do now but make sure.  

Please include a human-friendly description with any PR you make. It's okay to use the AI to help translate if English is not your first language, but please structure it for a human. You can include the standard point-by-point summary that AIs tend to give, but it must be prefaced with something human-optimised.  

### Making a PR

No too serious rules here, but try to keep them relatively focused and well structured. Prefer not to include too many unrelated changes in the same PR.  

I recommend using [gh stack](https://github.com/github/gh-stack) to make stacks of layered dependent PRs if you have something large that logically breaks up well. For example if you have a feature that requires a change to `hum` core, and also `hum_cpal` and `hum_flutter`, you might make a stack with 3 PRs, keeping the core logic changes in the first and then stacking the implementations on top.  

Obviously make sure that tests pass, your code is also tested well (but not excessively), formatting passes (use `bin/format` and `bin/format_rust` to check changes easily), and you're following project conventions and guidelines.  

### Requesting features and reporting bugs

You're free to [make an issue](https://github.com/alexobviously/squares/issues) for anything you want. Just be sure to explain clearly what you want and why you want it. We also have [discussions](https://github.com/alexobviously/squares/discussions) enabled for more open-ended stuff and requests for support that aren't bugs.  

For bugs, please include a clear explanation of what the issue is, any sort of debugging or diagnosis you were able to do yourself, and steps explaining how to reproduce the issue. Of course this is all best effort, don't hesitate to report things even if you just got some mystery bug a couple of times and have no idea what's going on.  