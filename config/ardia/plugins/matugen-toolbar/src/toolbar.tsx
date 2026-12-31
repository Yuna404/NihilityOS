import type { ViewContext } from "ardia/ui";
import { changed, isDark } from "ardia/theme";
import { NativeSlot } from "ardia/widgets";

export default function Toolbar(_props: {}, cx: ViewContext<{}>) {
  const [dark, setDark] = cx.useState<boolean>(() => isDark());
  const wired = cx.useRef<boolean>(false);

  if (!wired.current) {
    wired.current = true;
    changed.on(() => setDark(isDark()));
  }

  return (
    <div class={dark ? "relative size-full" : "relative size-full bg-surface/75"}>
      <NativeSlot />
    </div>
  );
}
