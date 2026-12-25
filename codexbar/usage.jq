def pct($n): (($n + 0.5) | floor | tostring) + "%";
def remaining($n): (100 - ($n // 0) | if . < 0 then 0 elif . > 100 then 100 else . end);
def window($n; $fallback):
  if $n == null then $fallback
  elif $n == 300 then "5h"
  elif $n == 10080 then "7d"
  elif $n == 43200 then "30d"
  elif $n >= 1440 then pct($n / 1440) | sub("%$"; "d")
  elif $n >= 60 then pct($n / 60) | sub("%$"; "h")
  else "\($n)m" end;
def iso_epoch($value):
  if ($value | type) != "string" or $value == "" then null
  else
    ($value | sub("\\.[0-9]+(?=Z$)"; "")) as $clean |
    if ($clean | test("Z$")) then
      try ($clean | fromdateiso8601) catch null
    else
      try ((($clean[0:19] | strptime("%Y-%m-%dT%H:%M:%S") | mktime) - $offset)) catch null
    end
  end;
def description_epoch($description; $now):
  if ($description | type) != "string" or $description == "" then null
  else
    ($description | capture("Resets\\s+in\\s+(?<amount>[0-9]+)\\s*(?<unit>minute|minutes|hour|hours|second|seconds)"; "i") // null) as $relative |
    ($description | capture("Resets\\s+(?<hour>[0-9]{1,2}):(?<minute>[0-9]{2})\\s*(?<ampm>AM|PM)"; "i") // null) as $daily |
    ($description | capture("Resets\\s+(?<month>[A-Za-z]+)\\s+(?<day>[0-9]{1,2}),?\\s+(?<year>[0-9]{4})\\s+(?<hour>[0-9]{1,2}):(?<minute>[0-9]{2})\\s*(?<ampm>AM|PM)"; "i") // null) as $absolute |
    if $relative != null then
      ($relative.amount | tonumber) as $amount |
      (($relative.unit | ascii_downcase) as $unit |
        if ($unit | test("^hour")) then $amount * 3600
        elif ($unit | test("^minute")) then $amount * 60
        else $amount end) + $now
    elif $absolute != null then
      try (("\($absolute.month) \($absolute.day) \($absolute.year) \($absolute.hour):\($absolute.minute) \($absolute.ampm)" | strptime("%b %d %Y %I:%M %p") | mktime) - $offset) catch null
    elif $daily != null then
      (($now + $offset) | gmtime) as $today |
      try (
        (("\($today[0])-\($today[1] + 1)-\($today[2]) \($daily.hour):\($daily.minute) \($daily.ampm)" | strptime("%Y-%m-%d %I:%M %p") | mktime) - $offset) as $candidate |
        if $candidate <= $now then $candidate + 86400 else $candidate end
      ) catch null
    else null end
  end;
def reset_epoch($resets_at; $reset_description; $now):
  iso_epoch($resets_at) // description_epoch($reset_description; $now);
def reset_minutes($resets_at; $reset_description; $now):
  reset_epoch($resets_at; $reset_description; $now) as $epoch |
  if $epoch == null then null else (((($epoch - $now) / 60) | floor) | if . < 0 then 0 else . end) end;
def reset_window($resets_at; $reset_description; $window_minutes; $fallback; $now):
  reset_minutes($resets_at; $reset_description; $now) as $remaining |
  if $remaining != null then window($remaining; "") else window($window_minutes; $fallback) end;
def money($n): if $n == null then "" elif $n == ($n|floor) then "$\($n|floor)" else "$\(($n*100|round)/100)" end;
def detail($pattern): [.usage.details[]?.rows[]? | select((.label // "") | test($pattern; "i")) | .value][0] // null;
def amount($x): if $x == null then null else (($x|tostring|gsub("[$,]"; "")) | tonumber?) end;
def lineparts($p):
  ($p.usage.primary.usedPercent // null) as $p1 |
  ($p.usage.secondary.usedPercent // null) as $p2 |
  ($p.usage.tertiary.usedPercent // null) as $p3 |
  ($p.usage.primary.windowMinutes // null) as $w1 |
  ($p.usage.secondary.windowMinutes // null) as $w2 |
  ($p.usage.tertiary.windowMinutes // null) as $w3 |
  ($p.usage.primary.resetsAt // null) as $r1 |
  ($p.usage.secondary.resetsAt // null) as $r2 |
  ($p.usage.tertiary.resetsAt // null) as $r3 |
  ($p.usage.primary.resetDescription // null) as $d1 |
  ($p.usage.secondary.resetDescription // null) as $d2 |
  ($p.usage.tertiary.resetDescription // null) as $d3 |
  ($p.usage.openRouterUsage.usedPercent // $p.usage.primary.usedPercent // null) as $or_pct |
  (amount(detail("^Remaining$")) // amount($p.usage.openRouterUsage.balance)) as $balance |
  (amount(detail("^(API key|Workspace).*(limit|budget|cap)$")) // amount($p.usage.openRouterUsage.keyLimit)) as $limit |
  (amount(detail("^(API key|Workspace).*(used|spent)$")) // amount($p.usage.openRouterUsage.keyUsage)) as $used0 |
  ($used0 // (amount(detail("^(API key|Workspace).*remaining$")) as $rem | if $rem != null and $limit != null then [$limit - $rem, 0] | max else null end)) as $used |
  (if $p.provider == "openrouter" then
    (if $used != null and $limit != null then [money($used), money($limit)] | join("/")
     elif $limit != null and $or_pct != null then [money($limit * $or_pct / 100), money($limit)] | join("/")
     elif $balance != null then money($balance)
     elif $or_pct != null then pct(remaining($or_pct)) + "/key" else null end) as $key |
    (if $balance != null and $key != null and $key != money($balance) then [$key, "bal " + money($balance)] else [$key] end | map(select(. != null)))
   elif $p.provider == "copilot" then (if $p1 != null then [pct(remaining($p1))] else [] end)
   elif $p.provider == "codex" and $p.credits.codexCreditLimit.remainingPercent != null and $p1 == null and $p2 == null and $p3 == null then [pct($p.credits.codexCreditLimit.remainingPercent)]
   elif $p.provider == "opencodego" then
     ([(if $p1 != null then pct(remaining($p1)) + "/" + reset_window($r1; $d1; $w1; "P"; $now) else null end),
       ([$p2, $p3] | map(select(. != null) | pct(remaining(.))) | if length == 0 then null else join(" ") end)] | map(select(. != null)))
   else
     ([(if $p1 != null then pct(remaining($p1)) + "/" + reset_window($r1; $d1; $w1; "P"; $now) else null end),
       (if $p2 != null then pct(remaining($p2)) + "/" + reset_window($r2; $d2; $w2; "S"; $now) else null end),
       (if $p3 != null then pct(remaining($p3)) + "/" + reset_window($r3; $d3; $w3; "T"; $now) else null end)] | map(select(. != null)))
   end) as $parts |
  (if ($parts|length) == 0 then ["n/a", ""] elif ($parts|length) == 1 then [$parts[0], ""] else [$parts[0], ($parts[1:] | join(" "))] end) as $lines |
  ([ $p1, $p2, $p3, (if $p.provider == "openrouter" then $or_pct else null end), (if $p.provider == "codex" and $p1 == null and $p2 == null and $p3 == null and $p.credits.codexCreditLimit.remainingPercent != null then 100 - $p.credits.codexCreditLimit.remainingPercent else null end)] | map(select(. != null) | remaining(.)) | if length == 0 then 100 else min end) as $min |
  (if $p.provider == "openrouter" and $limit == null and $balance != null then (if $balance <= 5 then "critical" elif $balance <= 10 then "warning" else "normal" end)
   elif $min <= 10 then "critical" elif $min <= 30 then "warning" else "normal" end) as $state |
  [$p.provider, $lines[0], $lines[1], $state] | @tsv;
map(select((.error // false) == false))[] | lineparts(.)
