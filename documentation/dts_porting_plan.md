# Device Tree Porting Plan

## Overview
Porting device tree nodes from the stock Samsung kernel to the mainline/close-to-mainline PostmarketOS kernel for the Samsung GTA2SWIFI (SM-T380).

## Files
- **Source (Stock) DTS**: `temp_samfw/stock_rev02.dts`
- **Target (Custom) DTS**: `pmbootstrap_work/pmbootstrap/cache_git/pmaports/device/testing/linux-postmarketos-qcom-msm89x7/gta2swifi_pmos.dts`

## Tools
- `dtsanalysis/dts_port.py`: Extracts specific nodes from a DTS file based on regex.
- `dtsanalysis/dts_operations.py`: Core logic for node extraction (brace matching).

## Tool Development Strategy
- **Goal**: Enhance `dtsanalysis` to be a robust Device Tree manipulation toolkit.
- **Methodology**: 
    - Move beyond simple text/regex parsing to AST-based (Abstract Syntax Tree) manipulation where possible (leveraging `dts_parser.py`).
    - **Avoid** `sed` or simple string replacement for complex structure changes to prevent syntax corruption.
    - Ensure tools handle nested nodes, context extraction, and property injection safely.
    - Modularize logic: Separation of parsing, analysis, and modification (splicing/patching).

## Workflow
1. **Identify**: Determine which nodes need to be ported (e.g., specific regulators, panels, or peripheral configurations).
2. **Extract**: Run `python3 dtsanalysis/dts_port.py temp_samfw/stock_rev02.dts "<node_regex>" > temp_fragment.dts` to extract the node.
3. **Analyze/Clean**: Inspect `temp_fragment.dts`. Ensure it contains only the node content you want to insert.
4. **Splice**: Run `python3 dtsanalysis/dts_splicer.py <target_dts> temp_fragment.dts <parent_node_name>`
   - *Example*: `python3 dtsanalysis/dts_splicer.py pmbootstrap_work/.../gta2swifi_pmos.dts temp_fragment.dts "&soc"`
   - This inserts the fragment *inside* the specified parent node, handling brace placement safely.
5. **Verify**: Build the DTB to check for syntax errors.

## Next Steps
- Determine the first set of nodes to port.
- Use `dts_port.py` to inspect them.
