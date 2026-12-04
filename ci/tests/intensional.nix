# gen-algebra: the intensional ENCODER — its refusals, its coordinate, and conservative equality.
#
# The constructor this file exercises took `name`, `closure` and `fn` from the caller and compared
# on `name` alone. Both halves are gone: the closure is no longer a caller argument, so an
# under-complete one is inexpressible, and the relation dispatches on the identity regime.
{
  lib,
  genAlgebra,
  genIdentity,
  ...
}:
let
  inherit (genAlgebra) mkIntensional conservativeEq;

  admits = e: (builtins.tryEval e).success;
  refuses = e: !(builtins.tryEval e).success;

  # ── the injected mint, and it is the REAL one ──
  #
  # `hashIdentity` lives DOWNSTREAM of this library, which is exactly why the constructor takes the
  # minting authority as a PARAMETER rather than reaching for it — importing it from `lib/` would
  # close a flake dependency cycle.
  #
  # ★ THE SUITE MAY TAKE IT ANYWAY, AND THAT IS A RULING. The zero-inputs contract binds the
  # LIBRARY, not this directory: what it protects is a consumer's closure, and a consumer resolves
  # `../lib` and never ci's lock (owner, 2026-08-20, den-hoag-soa1 — "ci/ has its own flake").
  #
  # ★ WHAT THAT BUYS, stated because the stand-in it replaces was honest about its own limits: a
  # stub could carry the CONSTRUCTOR's arms and nothing else, so the composition of encoder and
  # constructor was untested by construction — the one thing no suite on either side could reach.
  # These cells now run against the authority itself.

  # ── the registry ──
  #
  # `members` maps a constructor name to a builder over the INERT argument value. The builder is
  # where the behaviour lives, so two values sharing a `ctor` and differing in `args` are two
  # substitutions at one program point — Palmer's §5.1 example, which is the pair the shipped
  # relation called equal.
  registry = {
    revision = "r1";
    members = {
      addN = args: (x: x + args.n);
      mulN = args: (x: x * args.n);
    };
  };
  mk = mkIntensional genIdentity.hashIdentity registry;

  # A second registry differing ONLY in its declared revision, and a third differing only in its
  # member set. Both exist to show the coordinate covers the registry instance and not just
  # `(ctor, args)`.
  registryR2 = registry // {
    revision = "r2";
  };
  registryWiderMembers = registry // {
    members = registry.members // {
      subN = args: (x: x - args.n);
    };
  };
in
{
  ## The record, and the shape every shipped guard reads.

  flake.tests.intensional.test-mkIntensional-is-callable = {
    expr = (mk "addN" { n = 1; }) 5;
    expected = 6;
  };

  # `name` is the PROGRAM POINT and it is now DERIVED from the constructor rather than supplied by
  # the caller — which is what closes Def 5.7(3)'s hole, where two bodies could share one point.
  flake.tests.intensional.test-name-is-the-constructor = {
    expr = (mk "addN" { n = 1; }).name;
    expected = "addN";
  };

  # The reified closure IS `args`. It keeps its field name so every shipped shape guard still
  # admits the value, and there is no second thing a caller could under-supply.
  flake.tests.intensional.test-closure-is-the-argument-value = {
    expr =
      (mk "mulN" {
        n = 2;
        note = "kept";
      }).closure;
    expected = {
      n = 2;
      note = "kept";
    };
  };

  # ADMISSION, against the shipped shape guards written VERBATIM. An encoder-built value must pass
  # every one of them, or it is inadmissible everywhere the substrate reads an intensional value.
  # CONTROL, in the same cell: a record with no `name` fails all of them, so a run in which the
  # field-less arm passes has not tested this.
  flake.tests.intensional.test-shipped-shape-guards-admit = {
    expr =
      let
        v = mk "addN" { n = 1; };
        fieldless = {
          ctor = "addN";
          __functor = self: self;
        };
        # gen-dispatch/lib/core/rule.nix and gen-select/lib/constructors.nix, same predicate.
        isIntensional = x: builtins.isAttrs x && x ? name && x ? __functor && x ? closure;
        # gen-select/lib/constructors.nix, the `when`-selector limb of `isIdentified`.
        isIdentifiedFn = x: builtins.isAttrs x && x ? name && x ? __functor && x ? closure;
      in
      {
        encoderBuilt = isIntensional v && isIdentifiedFn v;
        controlFieldless = isIntensional fieldless || isIdentifiedFn fieldless;
      };
    expected = {
      encoderBuilt = true;
      controlFieldless = false;
    };
  };

  ## The refusals — each by name, each catchable.

  flake.tests.intensional.test-refuses-unknown-constructor = {
    expr = refuses (mk "notDeclared" { n = 1; });
    expected = true;
  };

  # `revision` is REQUIRED AND TOTAL. A registry without one is refused at construction rather than
  # defaulted, because a default would silently mean "no constraint" at the one place the constraint
  # does work — two registries with the same member names and different builder bodies are
  # indistinguishable to every builtin, so nothing else can catch the collapse.
  flake.tests.intensional.test-refuses-registry-without-revision = {
    expr = refuses (
      mkIntensional genIdentity.hashIdentity { inherit (registry) members; } "addN" { n = 1; }
    );
    expected = true;
  };

  flake.tests.intensional.test-refuses-registry-without-members = {
    expr = refuses (
      mkIntensional genIdentity.hashIdentity { inherit (registry) revision; } "addN" { n = 1; }
    );
    expected = true;
  };

  # CONTROL on the instrument: `tryEval` catches a named `throw` in this very run, so a `refuses`
  # cell above reports a refusal rather than an unrelated evaluation failure.
  flake.tests.intensional.test-control-tryEval-catches-a-named-throw = {
    expr = refuses (throw "boom") && admits "fine";
    expected = true;
  };

  ## The coordinate — what the mint is total over.

  # ★ THE CELL THAT REVERSES. Two values at ONE program point under differing substitutions behave
  # differently — `addN {n=1;} 5` is 6 and `addN {n=2;} 5` is 7 — and the shipped relation called
  # them EQUAL, which is Palmer's own §5.1 counterexample arriving in gen's own tree.
  #
  # RED CONTROL, in the same cell and required: comparing `name` alone STILL merges them. That is
  # what shows the pair is the witness and the new relation is what separates it, rather than the
  # pair having quietly stopped colliding.
  flake.tests.intensional.test-conservativeEq-separates-differing-args = {
    expr =
      let
        a = mk "addN" { n = 1; };
        b = mk "addN" { n = 2; };
      in
      {
        relation = conservativeEq a b;
        behavioursDiffer = (a 5) != (b 5);
        controlNameOnlyStillMerges = a.name == b.name;
      };
    expected = {
      relation = false;
      behavioursDiffer = true;
      controlNameOnlyStillMerges = true;
    };
  };

  flake.tests.intensional.test-conservativeEq-separates-different-constructors = {
    expr = conservativeEq (mk "addN" { n = 1; }) (mk "mulN" { n = 1; });
    expected = false;
  };

  # CONTROL: the relation is not false everywhere. Two INDEPENDENTLY CONSTRUCTED values with the
  # same coordinate mint one identity and compare equal — which a relation resting on allocation
  # identity could not deliver, and without which every splitting cell above passes vacuously.
  flake.tests.intensional.test-control-equal-coordinates-merge = {
    expr = conservativeEq (mk "addN" { n = 1; }) (mk "addN" { n = 1; });
    expected = true;
  };

  # ★ THE REGISTRY INSTANCE IS IN THE COORDINATE, and these are the two arms that show it. Nix has
  # no linking, so a builder's free variables include its registry module instance's whole lexical
  # scope; without that term two pins of the substrate would give one identity to two behaviours.
  # `revision` is the declared half and the member set is the derived half.
  flake.tests.intensional.test-registry-coordinate-discriminates = {
    expr =
      let
        base = mk "addN" { n = 1; };
        otherRevision = mkIntensional genIdentity.hashIdentity registryR2 "addN" { n = 1; };
        widerMembers = mkIntensional genIdentity.hashIdentity registryWiderMembers "addN" { n = 1; };
      in
      {
        revisionSeparates = conservativeEq base otherRevision;
        memberSetSeparates = conservativeEq base widerMembers;
      };
    expected = {
      revisionSeparates = false;
      memberSetSeparates = false;
    };
  };

  ## Cost — nothing is minted, and comparing forces the subject.

  # A registered construction is COMPARED, never minted (den-hoag-hhki8): it carries no digest, so
  # constructing one whose `args` carry a throwing thunk succeeds, and reading its `name` and calling
  # it both succeed. Its regime is the compared one, with no exact key; deciding about it compares its
  # declared subject, which is what reaches the thunk.
  flake.tests.intensional.test-registered-value-is-compared-never-minted = {
    expr =
      let
        v = mk "addN" {
          n = 1;
          rotten = throw "leaf";
        };
        i = genAlgebra.identityOf v;
      in
      {
        constructing = admits v.name;
        callable = admits (v 5);
        noMint = v.__mint ? minted;
        exact = genAlgebra.isExact i;
        regime = genAlgebra.regimeTagOf i;
        subject = builtins.attrNames v.__mint.unmintable.subject;
        comparingForces = refuses (
          conservativeEq v (
            mk "addN" {
              n = 1;
              rotten = throw "leaf";
            }
          )
        );
      };
    expected = {
      constructing = true;
      callable = true;
      noMint = false;
      exact = false;
      regime = "s";
      subject = [
        "args"
        "ctor"
        "registry"
      ];
      comparingForces = true;
    };
  };

  ## The non-exact arm — unmigrated and sealed values, which the encoder cannot produce.
  #
  # Both are hand-built records of the shape every shipped guard admits. Each pair shares ONE base
  # and overrides ONE key, because Nix `==` compares an attrset's values in name order with a
  # pointer fast path: two independently built records differ at `__functor` before any payload is
  # reached, and a cell built that way would measure the ordering accident, not the comparison.

  # ★ THE UNMIGRATED REGIME DECIDES ON CONTENT, NOT ON THE NAME (ADR-0034, den-hoag-3f39). Two
  # values at one program point with differing closures and differing behaviour used to compare
  # EQUAL on `name` alone — the coarsening Fig. 5 forbids. They now fall through to the reified
  # comparison, which does not identify them; neither carries `__mint`, so the unequal answer is a
  # refusal by name (den-hoag-jv430 Q3 "A"), never `false`.
  #
  # CONTROLS in the same cell: the pair still shares its name, so the name cannot be what separates
  # it; a value against itself and an inert equal-shaped rebound pair still identify, so the
  # relation is not constant-refusal; distinct names are not identified, so it is not constant-true.
  # The `closureOnly` pair shares the `fn` cell and differs in `closure` alone, so allocation cannot
  # separate it: it is the row that reds when `closure` leaves the comparison subject. The rebound
  # LAMBDA-carrying pair, separately allocated lambdas, is refused rather than called different.
  flake.tests.intensional.test-unmigrated-decides-on-content-not-name =
    let
      base = {
        name = "counter";
        closure = {
          k = 1;
        };
        fn = v: "${toString base.closure.k}:${v}";
        __functor = self: self.fn;
      };
      u1 = base;
      u7 = base // {
        closure = {
          k = 7;
        };
        fn = v: "7:${v}";
      };
      lambdaCarrying = _: {
        name = "counter";
        closure = { };
        fn = v: v;
        __functor = self: self.fn;
      };
    in
    {
      expr = {
        differingClosures = refuses (conservativeEq u1 u7);
        closureOnly = refuses (conservativeEq u1 (base // { closure.k = 7; }));
        behavioursDiffer = (u1 "x") != (u7 "x");
        regime = genAlgebra.regimeTagOf (genAlgebra.identityOf u1);
        controlNamesEqual = u1.name == u7.name;
        controlSelf = conservativeEq u1 u1;
        controlDistinctNames = refuses (conservativeEq u1 (base // { name = "other"; }));
        inertReboundEqual = conservativeEq (base // { closure.k = 1; }) (base // { closure.k = 1; });
        lambdaCarryingRebound = refuses (conservativeEq (lambdaCarrying 1) (lambdaCarrying 2));
      };
      expected = {
        differingClosures = true;
        closureOnly = true;
        behavioursDiffer = true;
        regime = "u";
        controlNamesEqual = true;
        controlSelf = true;
        controlDistinctNames = true;
        inertReboundEqual = true;
        lambdaCarryingRebound = true;
      };
    };

  # ★ THE DOMAIN BOUNDARY ON THE NON-EXACT ARM. `comparisonSubject` excludes NOTHING: a type record
  # carries no refusal-valued field (demanding an identity is gen-types' `idOf`, a function), so a
  # payload refusing under `__id` surfaces its own catchable throw exactly as one under any other key
  # does. The same boundary gen-select rules at `selectorEq` and pins with
  # `test-structural-fallthrough-forces-its-payload`, whose four arms this cell mirrors, driven in
  # BOTH non-exact regimes. The `__id` arm reds on a build that still excludes the retired field.
  #
  # The no-refusal arms are the cell's other half, not a nicety: without them the cell is green on a
  # build whose relation decides nothing. A self-referential payload sits on
  # the same boundary but aborts the evaluator uncatchably, so no cell can hold it; it is written at
  # `conservativeEq`'s binding instead.
  flake.tests.intensional.test-non-exact-arm-forces-its-payload =
    let
      decides = e: (builtins.tryEval e).success;
      shaped =
        regime:
        {
          name = "counter";
          closure = { };
          fn = v: v;
          __functor = self: self.fn;
        }
        // regime;
      arms =
        regime:
        let
          base = shaped regime;
          eqOn = a: b: conservativeEq (base // a) (base // b);
        in
        {
          withRefusingIdKey = decides (
            eqOn { __id = throw "identity: no mintable identity"; } {
              __id = throw "identity: no mintable identity";
            }
          );
          withOrdinaryKey = decides (eqOn { zz = throw "plain"; } { zz = throw "plain"; });
          withNoRefusal = eqOn { zz = "v"; } { zz = "v"; };
          withNoRefusalDiffering =
            let
              r = builtins.tryEval (eqOn { zz = "v"; } { zz = "w"; });
            in
            if r.success then r.value else "REFUSED";
        };
      boundary = {
        withRefusingIdKey = false;
        withOrdinaryKey = false;
        withNoRefusal = true;
        withNoRefusalDiffering = false;
      };
    in
    {
      expr = {
        unmigrated = arms { };
        sealed = arms {
          __mint.unmintable = {
            reason = "a lambda in an identity position";
            ctor = "counter";
          };
        };
      };
      # An unminted pair that is not the same value refuses by name (den-hoag-jv430 Q3 "A"); the
      # sealed regime carries `__mint` and keeps `false`.
      expected = {
        unmigrated = boundary // {
          withNoRefusalDiffering = "REFUSED";
        };
        sealed = boundary;
      };
    };

  # ★ THE CLOSURES-FIRST PREFIX LEAVES A THROWING FIELD TO THE RECORD'S `==`. Finding the function-valued
  # fields forces every field to WHNF, so without `tryEval` around each test a field that throws would
  # refuse a pair the bare `==` decides on an earlier attribute. Reds on a build that forces the field
  # bare. The control pair shares every field, so the cell is not green on a relation separating all.
  flake.tests.intensional.test-a-throwing-field-is-left-to-the-record-equality =
    let
      r =
        a: extra:
        {
          name = "p";
          inherit a;
          z = throw "a field with no value";
        }
        // extra;
    in
    {
      expr = {
        differ = refuses (conservativeEq (r 1 { }) (r 2 { }));
        differInSize = refuses (conservativeEq (r 1 { }) (r 1 { y = 1; }));
        decidesAtTheThrow = (builtins.tryEval (conservativeEq (r 1 { }) (r 1 { }))).success;
      };
      expected = {
        differ = true;
        differInSize = true;
        decidesAtTheThrow = false;
      };
    };

  # ★ THE COMPLETION WITNESS KEEPS WHAT THE ENCODER PROMISED (den-hoag-28dnv). Honest constructions still
  # decide by their declared subject, `hasDeclaredSubject` answers only for a value its producer completed,
  # and the comparison never applies a builder: the registry below aborts if it is, and an abort is
  # uncatchable, so a build that forces the behaviour reds the whole suite rather than this cell.
  flake.tests.intensional.test-a-completed-construction-keeps-its-subject-and-is-not-applied =
    let
      mk = genAlgebra.mkIntensional genIdentity.hashIdentity {
        revision = 1;
        members.mk = a: { marks = [ (toString a) ]; };
      } "mk";
      ab = genAlgebra.mkIntensional genIdentity.hashIdentity {
        revision = 1;
        members.x = _: abort "a comparison applied a builder";
      } "x";
      t1 = mk 1;
      composite =
        v:
        let
          p = genAlgebra.componentsPreimage genIdentity.hashIdentity [
            {
              path = [ "c" ];
              value = v;
            }
          ];
        in
        {
          name = "k";
          mark = genIdentity.hashIdentity "k" [ "tags" ] (_: p.tags);
          inherit (p) sealed;
        };
      propagating = v: {
        __mint.minted = "m";
        __sealed = (composite v).sealed;
      };
    in
    {
      expr = {
        twoConstructions = conservativeEq t1 (mk 1);
        reflexive = conservativeEq t1 t1;
        emptyUpdate = conservativeEq t1 (t1 // { });
        differingArgs = conservativeEq t1 (mk 2);
        declared = genAlgebra.hasDeclaredSubject t1;
        departedDeclared = genAlgebra.hasDeclaredSubject (t1 // { includes = [ "A" ]; });
        # a departed component is recorded in its map's departure record, never entered as one that holds
        componentDeclared =
          let
            m =
              (genAlgebra.componentsPreimage genIdentity.hashIdentity [
                {
                  path = [ "c" ];
                  value = t1 // {
                    args = 2;
                  };
                }
              ]).sealed;
          in
          !(m ? __departed && m.__departed ? c);
        # unequal subjects decide `false` before any stamp: a departed copy is never another term
        departedAgainstAnotherTerm = conservativeEq (t1 // { note = "x"; }) (mk 2);
        departedComponentAgainstAnotherTerm = genAlgebra.sealedCollisionEq "probe" (composite (
          t1 // { note = "x"; }
        )) (composite (mk 2));
        # one level down, through a minted component's propagated sealed map
        propagatedHonest = genAlgebra.sealedCollisionEq "probe" (composite (propagating t1)) (
          composite (propagating (mk 1))
        );
        departedPropagatedAgainstAnotherTerm = genAlgebra.sealedCollisionEq "probe" (composite (
          propagating (t1 // { note = "x"; })
        )) (composite (propagating (mk 2)));
        honestSubject = genAlgebra.comparisonSubject t1 == genAlgebra.comparisonSubject (mk 1);
        notApplied = conservativeEq (ab null) (ab null);
      };
      expected = {
        twoConstructions = true;
        reflexive = true;
        emptyUpdate = true;
        differingArgs = false;
        declared = true;
        departedDeclared = false;
        componentDeclared = false;
        departedAgainstAnotherTerm = false;
        departedComponentAgainstAnotherTerm = false;
        propagatedHonest = true;
        departedPropagatedAgainstAnotherTerm = false;
        honestSubject = true;
        notApplied = true;
      };
    };
}
