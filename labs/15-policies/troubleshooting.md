# Lesson 15 troubleshooting

| What you see | What it means | What to do |
| --- | --- | --- |
| EgressPoliciesApplied False, EgressPolicyNotFound | The Agent names a policy that is missing. | Apply `github-api` in `kagent`. |
| EgressPoliciesApplied False, InvalidEgressPolicy | The origin or a credential reference is invalid. | Use `https://api.github.com` with no path. |
| Ready True and the grant False | Grant admission does not block Ready. | Fix the policy. Do not treat Ready as proof the host is allowed. |
| The agent still cannot reach the host | The call used a different host, or the gateway denied it. | Read the egress log from lesson 4 and compare `http.host` to the policy origin. |

Healthy: `egresspolicy/github-api` exists, `github-reader` reports `EgressPoliciesApplied=True`, and Ready is True.
