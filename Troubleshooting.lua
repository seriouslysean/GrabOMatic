-- Development log, all in debug blocks (docs/dev.md, "Working build").
local _, ns = ...

--@debug@

function ns.StartWorkingLog()
	ns.toolkit:StartLog(ns.module, ns.db)
end

--@end-debug@
