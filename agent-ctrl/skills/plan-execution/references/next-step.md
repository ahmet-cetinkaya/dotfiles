# Next Step `/goal` Line

Every `/ac:*` command that closes its turn with a recommended next command adds, under that recommendation, one ready-to-paste `/goal <condition>` line so the session keeps working until that step is done. The command gives its own example condition.

- The condition is the done-state of the command recommended in this turn, not of a later step. When the recommendation depends on a verdict or outcome, the condition follows the recommendation chosen; a command's example covers only the recommendation it names.
- Every alternative path the turn offers beside the recommendation (another next command, or an optional step such as an explainer) gets its own ready-to-paste command and its own `/goal` line under it. "Name exactly one recommendation" limits the primary choice, not these alternatives.
- Write the condition as evidence the session can check, never as an action that needs the user's approval (approve, commit, push, merge, mark ready).
- Leave the line out when the recommendation is to stop or to wait for a user decision.
