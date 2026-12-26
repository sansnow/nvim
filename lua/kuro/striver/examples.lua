-- Original offline exercises for items without public blogs, plus two
-- starter problems. These are standalone functions, independent of a judge.
local examples = {}

local function add(slug, prompt, why, python, cpp)
  examples[slug] = {
    source = "KURO",
    prompt = prompt,
    approaches = { { why = why, code = { python = python, cpp = cpp } } },
  }
end

add(
  "pattern-1",
  "Print an n by n square of stars. For n = 2, print two rows of **.",
  "Every row has the same width. Build it once and print it n times. The output takes O(n²) time.",
  [=[def square(n):
    row = "*" * n  # All rows are identical.
    for _ in range(n):
        print(row)]=],
  [=[#include <iostream>
#include <string>
void square(int n) {
    if (n <= 0) return;
    std::string row(n, '*');  // Reuse this row for the whole square.
    for (int i = 0; i < n; ++i) std::cout << row << '\n';
}]=]
)

add(
  "two-sum",
  "Find two distinct indices whose values add up to the target. For [4, 4] and 8, return [0, 1]. Return an empty list if there is no pair.",
  "Look for the missing value among earlier entries. Checking before inserting prevents reusing the current index. Expected O(n) time and O(n) space.",
  [=[def two_sum(nums, target):
    seen = {}
    for i, value in enumerate(nums):
        if target - value in seen:
            return [seen[target - value], i]
        seen[value] = i  # Only future entries can pair with this one.
    return []]=],
  [=[#include <unordered_map>
#include <vector>
std::vector<int> twoSum(const std::vector<int>& nums, int target) {
    std::unordered_map<long long, int> seen;
    for (int i = 0; i < (int)nums.size(); ++i) {
        auto it = seen.find((long long)target - nums[i]);
        if (it != seen.end()) return {it->second, i};
        seen[nums[i]] = i;  // Store after checking so i cannot pair with itself.
    }
    return {};
}]=]
)

add(
  "pow(x,n)",
  "Compute x raised to an integer power n. Assume x is nonzero for negative n. For 2 and -3, return 0.125.",
  "Each time we halve the exponent, squaring the base preserves the remaining power. An odd exponent leaves one extra factor. O(log |n|) time and O(1) space.",
  [=[def power(x, n):
    if n < 0:
        x, n = 1 / x, -n
    answer = 1
    while n:
        if n % 2:
            answer *= x  # Keep the unpaired factor.
        x *= x
        n //= 2
    return answer]=],
  [=[double power(double x, int n) {
    long long k = n;  // Widen before negating the smallest int.
    if (k < 0) { x = 1 / x; k = -k; }
    double answer = 1;
    while (k) {
        if (k % 2) answer *= x;  // Keep the unpaired factor.
        x *= x;
        k /= 2;
    }
    return answer;
}]=]
)

add(
  "subsets-i",
  "List all subsets of distinct integers, including the empty set. For [1, 2], return [], [1], [2] and [1, 2].",
  "Before adding a value, all subsets that omit it already exist. Copy them with the value included to cover the other half. Output size is O(n · 2ⁿ).",
  [=[def subsets(nums):
    result = [[]]
    for x in nums:
        # Finish the copies before extending the original list.
        result += [part + [x] for part in result]
    return result]=],
  [=[#include <vector>
std::vector<std::vector<int>> subsets(const std::vector<int>& nums) {
    std::vector<std::vector<int>> out(1);
    for (int x : nums) {
        auto count = out.size();  // Only extend the previous generation.
        for (std::size_t i = 0; i < count; ++i) {
            auto part = out[i];
            part.push_back(x);
            out.push_back(part);
        }
    }
    return out;
}]=]
)

add(
  "subsets-ii",
  "List each distinct subset once, even if input values repeat. For [2, 2], return [], [2] and [2, 2].",
  "Sort so equal values are adjacent. An extra copy only extends subsets created by the previous copy. Extending older ones would repeat a result. Worst-case O(n · 2ⁿ) output.",
  [=[def unique_subsets(nums):
    nums = sorted(nums)
    result, previous = [[]], 0
    for i, x in enumerate(nums):
        start = previous if i and x == nums[i-1] else 0
        previous = len(result)  # Next duplicate starts here.
        result += [part + [x] for part in result[start:]]
    return result]=],
  [=[#include <algorithm>
#include <vector>
std::vector<std::vector<int>> uniqueSubsets(std::vector<int> nums) {
    std::sort(nums.begin(), nums.end());
    std::vector<std::vector<int>> out(1);
    std::size_t previous = 0;
    for (std::size_t i = 0; i < nums.size(); ++i) {
        std::size_t start = i && nums[i] == nums[i-1] ? previous : 0;
        previous = out.size();  // Next duplicate starts here.
        for (std::size_t j = start; j < previous; ++j) {
            auto part = out[j];
            part.push_back(nums[i]);
            out.push_back(part);
        }
    }
    return out;
}]=]
)

add(
  "removing-given-node-in-dll",
  "Given the head of a doubly linked list and a node in it, detach that node and return the new head. Nodes have prev and next links.",
  "Bridge both neighbors across the gap. If the left neighbor is missing, we removed the head. This takes O(1) time and space. The caller owns the detached node.",
  [=[def detach(head, node):
    left, right = node.prev, node.next
    if left:
        left.next = right
    else:
        head = right  # The first node has no predecessor.
    if right:
        right.prev = left
    node.prev = node.next = None
    return head]=],
  [=[struct Node { Node *prev, *next; };
Node* detach(Node* head, Node* node) {
    auto left = node->prev, right = node->next;
    if (left) left->next = right;
    else head = right;  // The first node has no predecessor.
    if (right) right->prev = left;
    node->prev = node->next = nullptr;
    return head;
}]=]
)

add(
  "shortest-job-first",
  "All jobs arrive together. Schedule them without interruption to minimize average waiting time. Return the floor of that average. For [3, 1, 2], waits are 0, 1 and 3, so return 1.",
  "Putting a shorter job before a longer one reduces their combined wait without delaying later jobs. Sorting gives this order in O(n log n) time.",
  [=[def average_wait(jobs):
    elapsed = total = 0
    for length in sorted(jobs):
        total += elapsed  # This job waits for every earlier job.
        elapsed += length
    return total // len(jobs) if jobs else 0]=],
  [=[#include <algorithm>
#include <vector>
long long averageWait(std::vector<int> jobs) {
    std::sort(jobs.begin(), jobs.end());
    long long elapsed = 0, total = 0;
    for (int length : jobs) {
        total += elapsed;  // Waiting ends when this job starts.
        elapsed += length;
    }
    return jobs.empty() ? 0 : total / jobs.size();
}]=]
)

add(
  "number-of-islands",
  "Count connected groups of '1' cells in a rectangular grid of '0' and '1'. Use four directions for LeetCode 200. For an eight-direction variant, also visit diagonal neighbors. The solution modifies the grid.",
  "Each unvisited land cell starts one island. Flood-fill it immediately so the scan cannot count it twice. Each cell is visited at most once. Time and worst-case stack space are O(rows × columns).",
  [=[def islands(grid):
    count = 0
    for i, row in enumerate(grid):
        for j, cell in enumerate(row):
            if cell != "1":
                continue
            count += 1
            stack = [(i, j)]
            grid[i][j] = "0"
            while stack:
                r, c = stack.pop()
                for x, y in ((r+1,c), (r-1,c), (r,c+1), (r,c-1)):
                    if 0 <= x < len(grid) and 0 <= y < len(row) and grid[x][y] == "1":
                        grid[x][y] = "0"  # Mark now so we push it only once.
                        stack.append((x, y))
    return count]=],
  [=[#include <utility>
#include <vector>
int islands(std::vector<std::vector<char>>& grid) {
    if (grid.empty()) return 0;
    int rows = grid.size(), cols = grid[0].size(), count = 0;
    std::vector<std::pair<int, int>> stack;
    auto visit = [&](int r, int c) {
        if (r < 0 || c < 0 || r >= rows || c >= cols || grid[r][c] != '1') return;
        grid[r][c] = '0';  // Mark now so we push it only once.
        stack.emplace_back(r, c);
    };
    for (int i = 0; i < rows; ++i) {
        for (int j = 0; j < cols; ++j) {
            if (grid[i][j] != '1') continue;
            ++count;
            visit(i, j);
            while (!stack.empty()) {
                auto [r, c] = stack.back();
                stack.pop_back();
                visit(r+1,c); visit(r-1,c); visit(r,c+1); visit(r,c-1);
            }
        }
    }
    return count;
}]=]
)

local lessons = {
  ["deletion-in-linked-list"] = "Keep a pointer to the predecessor. To remove its successor, link it directly to the successor’s next node. To delete the head, move the head forward. Check the empty and one-node cases.",
  ["insertion-in-linked-list"] = "To insert after a node, first point the new node at the old successor. Then point the predecessor at the new node. Reversing that order can lose the rest of the list.",
  ["deletion-in-doubly-ll"] = "Save the previous and next nodes. Connect the previous node forward and the next node backward, updating the head or tail if needed. Detach the removed node. Try the nearby practice exercise on removing a given node.",
  ["insertion-in-dll"] = "Save both neighbors. Connect the new node to each one, then update each neighbor to point back. At an endpoint, update the head or tail instead of following a missing neighbor.",
  ["implementation-using-different-ds"] = "A stack removes the newest entry, a queue removes the oldest. Try both with linked nodes and with an array. For an array queue, keep a circular head index so removing one entry never shifts all the others.",
}
for slug, prompt in pairs(lessons) do
  examples[slug] = { source = "KURO", prompt = prompt, approaches = {} }
end
return examples
