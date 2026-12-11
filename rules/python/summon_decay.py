"""HP wear shared by native/event-born golems and hives; twin of SummonRuntime."""


def seconds(spec, life):
    return life * float(spec['summon_decay']['stretch'])


def start(state, spec, life):
    state.pop('left', None)
    hp = float(state.get('max_hp', spec['summon_decay']['hive_hp']))
    state.update(max_hp=hp, hp=hp, decay_per_s=hp / seconds(spec, life), alive=True)


def step(state, dt):
    state['hp'] = max(0.0, state['hp'] - state['decay_per_s'] * dt)
    if state['hp'] <= state['max_hp'] * 1e-10:
        state.update(hp=0.0, alive=False)
    return state['alive']
