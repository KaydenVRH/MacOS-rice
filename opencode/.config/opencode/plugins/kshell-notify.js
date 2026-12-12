// kshell-notify — tell the user through kshell's notification centre.
//
// Installed beside herdr's plugin (which owns pane state); this one only talks
// to the desktop shell. A turn that ends after a real amount of work, or an
// agent that gets blocked, sends a card.
//
// KSHELL_NOTIFY_ALWAYS: a terminal being frontmost does not mean the *pane* is
// on screen — several agents can share one kitty window — so an agent's cards
// are never suppressed for focus. The turn-length gate still applies.
//
// Events, from the same stream herdr listens to:
//   chat.message      a turn started      -> stamp the start time
//   session.idle      a turn ended        -> "finished" (only if it took a while)
//   permission.asked  blocked on approval -> "needs you"
//   question.asked    waiting on an answer-> "needs you"
//   session.error     the turn failed     -> "stopped"

import { execFile } from "node:child_process";

const HELPER = `${process.env.HOME}/dotfiles/scripts/agent-notify.sh`;
const AGENT = "opencode";

function tell(kind, message, cwd) {
  // Fire and forget: a notification must never slow a turn down or fail it.
  execFile(
    HELPER,
    [kind, AGENT, message],
    {
      cwd,
      timeout: 4000,
      env: { ...process.env, KSHELL_NOTIFY_ALWAYS: "1" },
    },
    () => {},
  );
}

export const KshellNotifyPlugin = async (ctx) => {
  const cwd = typeof ctx?.directory === "string" && ctx.directory
    ? ctx.directory
    : process.cwd();
  // An idle event can arrive without a turn having run (a fresh session, an
  // attached client); only announce idle after a prompt of our own.
  let sawPrompt = false;

  return {
    "chat.message": async () => {
      sawPrompt = true;
      tell("stamp", "", cwd);
    },
    event: async ({ event }) => {
      switch (event?.type) {
        case "session.idle":
          if (!sawPrompt) break;
          sawPrompt = false;
          tell("done", "Session finished.", cwd);
          break;
        case "permission.asked":
          tell("attention", "Waiting for permission.", cwd);
          break;
        case "question.asked":
          tell("attention", "Asked you a question.", cwd);
          break;
        case "session.error":
          tell("error", "The session hit an error.", cwd);
          break;
        default:
          break;
      }
    },
  };
};

export default {
  id: "kshell.notify",
  server: KshellNotifyPlugin,
  setup() {},
};
