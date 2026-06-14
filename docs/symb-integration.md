# 1-symb-integration

check symbs setup .sh files, docker files and code. Investigate how it is brought and
pulled as a separate git repo into any project (in this case its website-builder) symd immediatly
hosts an agent from a docker container. hint: the way symb works is that in its setup
script. it finds the parent directory (website-builder since symb will be in website-builde/symb) and adds it as a volume to its docker. Which gives it read and write permissions on it only. which means symb agent can make changes to its files and code but no other files or directories.

## current project: crowdbylt
website-builder and others like it will have crowdbylt (the repo we are working on) as a gem dependency. also double check its setup .sh files and generators etc.

## this session goal
improve and make changes to crowdbylt to achieve the following outcome.
1. during setup. the the script should to a lookup of symb docker container that is part of the gems parent directory. If it finds it. It takes note of its details, port etc.

then in the setup. Add script commands to integration symbs pi-coding-agent intelegence into crowdbylt. so all the commands and stages and cards etc etc that we put together (essentially and prompt to ai to build/modify things) is now routed tighly and securely into symbs container for execution and editing.

as a quick test. lets add
AI agent bot icon either online(green) or offline(red) to crowdbylt main page (or header or whatever ui that is displayed on all pages or most pages of all not possible) clicking the icon should ping agent and show popup tooltip bubble with pointer comic style should show

`Thinking...` this is hard coded as a loading spinner with 3 dots moving
then when symb responds from pi agent container
replace `Thinking...`
with this `I'm here and ready. How can I help you next?`

just like my pi cli test i just did below

i prompted ping and got this
```
 widget: Thinking...

 response: I'm here and ready. How can I help you next?
```

