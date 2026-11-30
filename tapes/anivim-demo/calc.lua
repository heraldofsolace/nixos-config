local M = {}

function M.add(a, b)
    return a + b
end

function M.mul(a, b)
    return a * b
end

-- HACK: naive, no overflow checks
function M.sum(list)
    local total = 0
    for _, n in ipairs(list) do
        total = M.add(total, n)
    end
    return total
end

return M
