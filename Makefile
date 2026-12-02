ignore-age           ?= 0
foundry-ignore-age    = $(if $(or $(word 2,$(ignore-age)),$(filter-out 0 1,$(ignore-age))),$(error ignore-age must be 0 or 1),$(if $(filter 1,$(ignore-age)),--ignore-age,))

all                   :; forge build
clean                 :; forge clean
install-foundry       :; ./scripts/setup-foundry/setup-foundry.sh install --release "$(release)" $(foundry-ignore-age)
select-foundry        :; ./scripts/setup-foundry/setup-foundry.sh select $(foundry-ignore-age)
verify-foundry        :; ./scripts/setup-foundry/setup-foundry.sh verify --release "$(release)" $(foundry-ignore-age)
test-setup-foundry    :; ./scripts/setup-foundry/test-setup-foundry.sh
                         # Usage example: make test match=SpellIsCast
test                  :; ./scripts/test-dssspell-forge.sh no-match="$(no-match)" match="$(match)" block="$(block)"
                         # Fails if DssSpell or DssSpellAction exceed the size limits (other contracts, e.g. DssExecLib, are ignored)
check-size            :; forge build --sizes --json src/DssSpell.sol 2>/dev/null | jq -e '{DssSpell, DssSpellAction} | ., all(.[]; .runtime_margin >= 0 and .init_margin >= 0)'
estimate              :; forge build --quiet; BYTECODE=$$(jq -r '.bytecode.object' out/DssSpell.sol/DssSpell.json); GAS=$$(cast estimate --create $$BYTECODE); echo "Estimated gas: $$GAS"
deploy                :; ./scripts/deploy.py
deploy-info           :; ./scripts/get-deploy-info.sh tx=$(tx)
verify                :; ./scripts/verification/verify.py DssSpell $(addr)
flatten               :; forge flatten src/DssSpell.sol --output out/flat.sol
diff-deployed-spell   :; ./scripts/diff-deployed-dssspell.sh $(spell)
check-deployed-spell  :; ./scripts/check-deployed-dssspell.sh
cast-on-tenderly      :; cd ./scripts/cast-on-tenderly && npm --silent ci && npm start -- $(spell)
archive-spell         :; ./scripts/archive-dssspell.sh "$(if $(date),$(date),$(shell date +'%Y-%m-%d'))"
diff-archive-spell    :; ./scripts/diff-archive-dssspell.sh "$(if $(date),$(date),$(shell date +'%Y-%m-%d'))"
feed                  :; ./scripts/check-oracle-feed.sh $(pip)
feed-lp               :; ./scripts/check-oracle-feed-lp.sh $(pip)
wards                 :; ./scripts/wards.sh $(target)
time                  :; ./scripts/time.py date="$(date)" stamp="$(stamp)"
exec-hash             :; ./scripts/hash-exec-copy.py date="$(date)"
opt-cost              :; ./scripts/get-opt-relay-cost.sh $(spell)
arb-cost              :; ./scripts/get-arb-relay-cost.sh $(spell)
rates                 :; ./scripts/rates.sh $(pct)
safeharbor-generate   :; @npm --silent ci --prefix scripts/safeharbor && npm run --prefix scripts/safeharbor --silent generate
safeharbor-inspect    :; @npm --silent ci --prefix scripts/safeharbor && npm run --prefix scripts/safeharbor --silent inspect
safeharbor-test-spell :; @npm --silent ci --prefix scripts/safeharbor && ./scripts/safeharbor/verify-on-local-fork.sh "$(block)"
safeharbor-verify     :; @npm --silent ci --prefix scripts/safeharbor && npm run --prefix scripts/safeharbor --silent verify
