hl.config({
    input = {
        kb_layout = "br,nandvorak",
        -- sensitivity = -0.25,
            accel_profile = "flat",
            },
            -- Uncomment the section below to enable software cursors; this can help with cursor display or behavior issues
            -- cursor = {
            --     no_hardware_cursors = 1,
        -- },
    })

    hl.device({
        name = "xppen-deco-01-v3-pen",
        output  = "DP-1",
    })
