# Explore Symb Integration and Setup

> [!ATTENTION]
> This ticket is a quick record of the idea, not an implementation-ready task.
> It needs to be fleshed out before work starts. Several concepts still need to be brainstormed, decided on, and written down.

## Goal
Investigate how to integrate the symb docker container into the `crowdbylt` setup and command workflow.

## Idea Summary
The goal is to allow `crowdbylt` to interact with a symb agent running in a docker container (accessible from its parent directory). This includes finding the right ports/details during setup and routing commands to it.

## Context
- `symb` is designed to be pulled as a separate git repo into projects.
- It runs an agent in a docker container.
- `crowdbylt` will be a gem dependency for projects using symb.

## Scope
- Analyze existing `.sh` setup files and docker configurations in the parent directory.
- Define how `crowdbylt` will discover the symb container during its own setup/installation.
- Plan the mechanism for routing commands and instructions to the symb pi-coding-agent.

## Discovery Plan
- [ ] Identify a reliable way to locate the `symb` container from the host application's environment.
- [ ] Determine which configuration parameters in `crowdbylt` will store the discovered container's details.
- [ ] Design a mechanism for communicating between the `crowdbylt` engine and the symb agent.


## Out Of Scope
- Implementing the UI bot icon (this will be a separate ticket).
- Full automation of the entire developer workflow.

## Open Questions
- [ ] How exactly will `crowdbylt` setup scripts find the docker container? (Environment variables, specific file existence, etc.?)
- [ ] What is the mechanism for "routing commands and stages" to the symb container?
- [ ] How will security be maintained when allowing `crowdbylt` to interact with the symb container?
- [ ] Are there existing hooks in `crowdbylt` that can be used for this?
- [ ] Should the discovery happen during `install_generator` or as a separate command/task?
- [ ] If multiple containers are found, how will we pick the right one?

## Proposed Implementation Notes
- **Discovery Mechanism**: The `install_generator` will attempt to locate the `symb` directory relative to the Rails project root. If found, it will attempt to identify the running container associated with that path (e.g., via labels or specific naming conventions).
- **Configuration**: The discovered container details (e.g., `CONTAINER_NAME`, `PORT`) will be stored in the project's environment configuration (e.g., `.env` or via the `crowdbylt.rb` initializer).
- **Communication**: A new service, `Symb::Client`, will be implemented to handle the routing of commands and stage updates to the container. This may involve using `docker exec` via a local shell command or direct network requests if the container exposes an API.
- **Security**: The connection will be scoped to the discovered container only.

## Acceptance Criteria
- [x] A clear plan for the setup script modification is established.
- [x] The technical path for command routing to symb is defined.
- [x] Open questions are addressed or intentionally deferred to implementation tickets.
- [ ] The investigation is complete, and the plan is ready for conversion into actionable implementation tickets.

## Verification
- [ ] Review the ticket with the user.
- [ ] Confirm whether this remains one ticket or should be split.

## Progress Notes
- Started: moved to in-progress and began investigating setup integration.
- Completed: investigated existing generator and initializer templates.
- Verified: identified potential for integrating symb lookup into the install generator.
