---
name: simulink-r2020b
description: Inspect, modify a separate copy of, and test trusted MATLAB Simulink R2020b models with the local sl20 MCP worker or offline MATLAB scripts. Use for R2020b model wiring, bus definitions, library resolution and sampled tests.
---

# Simulink R2020b

Use the local sl20 tools for R2020b. The MCP process owns a separate MATLAB worker. It cannot see the desktop workspace. When the user has already initialized a model, library or bus in desktop MATLAB use the offline entry point in that session. Never attach an external agent to restricted intranet data. Use the standalone scripts there without MCP.

## Inspect

- Start with session_info. Open a trusted absolute .slx path with model_open and ordered dependency folders. Model callbacks may run. For projects that require custom initialization, use the local session that already ran it.
- model_overview gives direct block counts and solver. Read one scope with model_read. Use model_find with text or type and follow=true for linked contents. On large models, narrow depth, use offset and limit. Reuse IDs as blk_42 or exact returned paths. IDs in linked instances can resolve only by path.
- model_query_params reads simple parameters by names. bus_read lists base definitions or the named object's immediate elements. bus_compare reads a trusted reference MAT locally and reports direct and nested changes. bus_load imports only fresh Bus names on explicit request. No automatic replacements. Keep workspace objects separate from model declarations and compiled signal types.

## Edit one scope on a copy

Use model_edit with model, scope, a new absolute .slx output and operations. Supply a clean saved source. It remains open. Use the returned copy name for follow-up calls. Resolve blocks from the latest read after changing links. Supported ops are add_block (type, name, optional ref and params), configure (block, params), disconnect and connect (target), and delete_block (block). Target syntax is `blk_3.y1 -> #scale.u1`. A new ref is valid only in this edit. Use explicit Position [left,top,right,bottom] for new blocks near their neighbors or let new blocks use the free rows below. Existing coordinates stay fixed unless explicitly configured. A linked scope must be prepared as a local copy first. No Stateflow-internal or physical-port edits in this version.

Keep strict on for final copies. An edit error or failed strict check discards only its new copy. model_check inspects open inputs, outputs, dangling branches, inactive and missing links and rectangle overlaps. Verify both connectivity and appearance. This is not a compiler or a complete line-crossing analysis.

## Validate

Use model_test with a finite positive stop and checks [{signal,start,finish,min,max,mode}]. The signal starts at the root output block name and may include bus fields. Modes all and any apply to samples in an inclusive time window. Empty windows and nonfinite values fail. A trusted MAT can supply a Dataset named ds. Inputs are ordered by port number. Distinguish successful simulation, asserted behavior, and actual diagnostic response.

## Offline

Add only the plugin's matlab directory to the MATLAB path. Call `sl20_run('model_read',struct('model',bdroot,'scope',gcs))`. Other tools use the same arguments via struct or JSON. For an isolated smoke test add tests and run sl20_test. Use project-specific migration scripts for complex routes. Report the tested model, checks, uncovered paths, and any environmental limits.