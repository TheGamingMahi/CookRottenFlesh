-- main.lua

-- Import necessary Java classes
local material = import("$.Material")
local furnaceRecipeClass = import("$.inventory.FurnaceRecipe")
local itemStackClass = import("$.inventory.ItemStack")

-- Configuration variables (with defaults)
local isPluginEnabled = true
local outputMaterialName = "LEATHER" -- Name of the Material enum
local outputMaterial = nil -- Will hold the actual Material object
local xpAmount = 0.1 -- Experience gained from smelting (default for leather)

-- Plugin enable message and config loading
plugin.onEnable(function()
    -- Export the default config.yml from the plugin's .lkt folder to its data folder
    -- This only copies the file if it doesn't already exist.
    plugin.exportResource("config.yml", false) -- false means don't replace if exists

    -- Load the configuration
    local config = plugin.getStorageObject("config.yml")

    -- Load values from config with existence checks
    if config:exists("plugin-enabled") then
        isPluginEnabled = config:getValue("plugin-enabled")
    else
        logger.severe("Config key 'plugin-enabled' is missing! Disabling plugin.")
        isPluginEnabled = false
    end

    if config:exists("output-item") then
        outputMaterialName = config:getValue("output-item")
    else
        logger.warn("Config key 'output-item' is missing, using default (LEATHER).")
    end

    if config:exists("experience") then
        local configXp = config:getValue("experience")
        if type(configXp) == "number" and configXp >= 0 then
            xpAmount = configXp
        else
             logger.warn("Config 'experience' is invalid, using default (0.1). Value: " .. tostring(configXp))
        end
    else
         logger.info("Config key 'experience' is missing, using default (0.1).")
    end

    -- Attempt to get the Material object based on the configured name
    -- Use pcall to handle cases where the name might be invalid
    local success, result = pcall(function()
        return material[outputMaterialName]
    end)

    if success and result and type(result) == "userdata" then
        outputMaterial = result
        logger.info("Output material set to: " .. outputMaterialName)
    else
        logger.warn("Configured output-item '" .. outputMaterialName .. "' is invalid or not found. Using default LEATHER.")
        outputMaterial = material.LEATHER -- Fallback to default
        outputMaterialName = "LEATHER"
    end

    if isPluginEnabled then
        -- Create and register the custom furnace recipe
        -- FurnaceRecipe(Result, Source)
        -- Result: ItemStack
        -- Source: Material (input material)
        local resultItemStack = luajava.new(itemStackClass, outputMaterial, 1) -- 1 output item
        local furnaceRecipe = luajava.new(furnaceRecipeClass, resultItemStack, material.ROTTEN_FLESH)
        
        -- Check if furnaceRecipe was created successfully
        if not furnaceRecipe then
             logger.severe("Failed to create the FurnaceRecipe object!")
             return
        end

        -- Try to set experience (This method might not exist in older versions like 1.8.8)
        -- Use pcall to safely attempt the call
        local xpSuccess, xpError = pcall(function()
            if type(furnaceRecipe.setExperience) == "function" then
                furnaceRecipe:setExperience(xpAmount)
                logger.info("Experience for smelting set to: " .. xpAmount)
            else
                logger.warn("setExperience method not found on FurnaceRecipe. Skipping XP setting.")
            end
        end)
        
        if not xpSuccess then
             logger.warn("Error setting experience (might be unsupported in this MC version): " .. tostring(xpError))
        end

        -- Add the recipe to the server
        local successAdd = plugin.getServer():addRecipe(furnaceRecipe)

        if successAdd then
            logger.info("CookRottenFlesh plugin enabled!")
            logger.info("Smelting Rotten Flesh into: " .. outputMaterialName)
        else
            logger.severe("Failed to add the custom furnace recipe!")
            -- isPluginEnabled = false -- Optional: Disable plugin functionality if recipe fails
        end
    else
        logger.info("CookRottenFlesh plugin is installed but currently disabled via config.")
    end
end)

-- Plugin disable message
plugin.onDisable(function()
    logger.info("CookRottenFlesh plugin disabled! Note: The recipe might still be active until server reload/restart.")
end)
