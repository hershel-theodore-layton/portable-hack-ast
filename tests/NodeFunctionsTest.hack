/** portable-hack-ast is MIT licensed, see /LICENSE. */
namespace HTL\Pha\Tests;

use namespace HH\Lib\{C, File, Str, Vec};
use namespace HTL\{Pha, TestChain};
use function version_compare;
use const HHVM_VERSION;

/**
 * The tests in this class are in no particular order.
 * New tests are just appended to the end (right before fixtures).
 * Test and provider names are snake_case, because:
 *  - It is a style I am used to.
 *  - Most of them refer to a snake_case function name.
 *  - Reading whole sentences in snake_case is easier
 *    to me than reading the same sentence in camelCase.
 */
<<TestChain\Discover>>
async function node_functions_test_async(
  TestChain\Chain $chain,
)[defaults]: Awaitable<TestChain\Chain> {
  $fixtures = new Fixtures\Fixtures(
    new Fixtures\Math(await parse_fixture_async('001_math.hack')),
    new Fixtures\Tiny(await parse_fixture_async('002_tiny.hack')),
  );

  return $chain->group(__FUNCTION__)
    ->testWith2Params(
      'provide_node_get_group',
      ()[]: vec<(Pha\Node, Pha\NodeGroup)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\SCRIPT_NODE, Pha\NodeGroup::SYNTAX),
          tuple($math->declarationList, Pha\NodeGroup::SYNTAX),
          tuple($math->namespaceDeclarationHeader, Pha\NodeGroup::SYNTAX),
          tuple($math->namespaceToken, Pha\NodeGroup::TOKEN),
          tuple($math->licenseComment, Pha\NodeGroup::TRIVIUM),
        ];
      },
      (
        Pha\Node $node,
        Pha\NodeGroup $expected,
      )[] ==> {
        expect(Pha\node_get_group($node))->toEqual($expected);
      },
    )
    ->testWith2Params(
      'test_node_get_elaborated_group',
      ()[]: vec<(Pha\Node, Pha\NodeElaboratedGroup)> ==> {
        $math = $fixtures->math;
        // Future test: Access a Missing node to get `::MISSING`.
        return vec[
          tuple(Pha\SCRIPT_NODE, Pha\NodeElaboratedGroup::SYNTAX),
          tuple($math->declarationList, Pha\NodeElaboratedGroup::LIST),
          tuple($math->namespaceDeclarationHeader, Pha\NodeElaboratedGroup::SYNTAX),
          tuple($math->namespaceToken, Pha\NodeElaboratedGroup::TOKEN),
          tuple($math->licenseComment, Pha\NodeElaboratedGroup::TRIVIUM),
        ];
      },
      (
        Pha\Node $node,
        Pha\NodeElaboratedGroup $group,
      )[] ==> {
        expect(Pha\node_get_elaborated_group($node))->toEqual($group);
      },
    )
    ->testWith2Params(
      'test_node_get_kind',
      ()[]: vec<(Pha\Node, Pha\Kind)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\SCRIPT_NODE, Pha\KIND_SCRIPT),
          tuple($math->declarationList, Pha\KIND_NODE_LIST),
          tuple(
            $math->namespaceDeclarationHeader,
            Pha\KIND_NAMESPACE_DECLARATION_HEADER,
          ),
          tuple($math->namespaceToken, Pha\KIND_NAMESPACE),
          tuple($math->licenseComment, Pha\KIND_DELIMITED_COMMENT),
        ];
      },
      (Pha\Node $node, Pha\Kind $kind)[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\node_get_kind($script, $node))->toEqual($kind);
      },
    )
    ->testWith2Params(
      'provide_syntax_get_members',
      ()[]: vec<(Pha\Syntax, vec<Pha\Member>)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\SCRIPT_NODE, vec[Pha\MEMBER_SCRIPT_DECLARATIONS]),
          tuple($math->declarationList, vec[]),
          tuple(
            $math->namespaceDeclarationHeader,
            vec[Pha\MEMBER_NAMESPACE_KEYWORD, Pha\MEMBER_NAMESPACE_NAME],
          ),
        ];
      },
      (
        Pha\Syntax $node,
        vec<Pha\Member> $member_names,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\syntax_get_members($script, $node))->toEqual($member_names);
      },
    )
    ->test(
      'test_as_nonnil',
      ()[] ==> {
        expect(Pha\as_nonnil(Pha\SCRIPT_NODE))->toEqual(Pha\SCRIPT_NODE);
        expect(() ==> Pha\as_nonnil(Pha\NIL))->toThrowPhaException(
          'as_nonnil got NIL',
        );
      },
    )
    ->testWith2Params(
      'test_node_get_first_child',
      ()[]: vec<(Pha\NillableNode, Pha\NillableNode)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\SCRIPT_NODE, $math->declarationList),
          tuple($math->declarationList, $math->namespaceDeclaration),
          tuple($math->namespaceDeclaration, $math->namespaceDeclarationHeader),
          tuple($math->namespaceDeclarationHeader, $math->namespaceToken),
          tuple($math->namespaceToken, $math->licenseComment),
          tuple($math->licenseComment, Pha\NIL),
          tuple(Pha\NIL, Pha\NIL),
        ];
      },
      (
        Pha\NillableNode $parent,
        Pha\NillableNode $first_child,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\node_get_first_child($script, $parent))->toEqual($first_child);
      },
    )
    ->test('test_node_get_first_childx', ()[] ==> {
      $math = $fixtures->math;
      expect(
        Pha\node_get_first_childx($math->script, $math->declarationList),
      )->toEqual(Pha\node_get_first_child($math->script, $math->declarationList));
      expect(
        () ==> Pha\node_get_first_childx($math->script, $math->licenseComment),
      )->toThrowPhaException(
        'expected at least one child, got delimited_comment with 0 children.',
      );
    })
    ->testWith2Params(
      'test_node_get_parent',
      ()[]: vec<(Pha\Node, Pha\Node)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\SCRIPT_NODE, Pha\SCRIPT_NODE),
          tuple($math->declarationList, Pha\SCRIPT_NODE),
          tuple($math->namespaceDeclaration, $math->declarationList),
          tuple($math->namespaceDeclarationHeader, $math->namespaceDeclaration),
          tuple($math->namespaceToken, $math->namespaceDeclarationHeader),
          tuple($math->licenseComment, $math->namespaceToken),
        ];
      },
      (
        Pha\Node $node,
        Pha\Node $parent,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\node_get_parent($script, $node))->toEqual($parent);
      },
    )
    ->testWith3Params(
      'test_node_get_child_at_offset',
      ()[]: vec<(Pha\NillableNode, int, ?Pha\Kind)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\SCRIPT_NODE, 0, Pha\KIND_NODE_LIST),
          tuple(Pha\SCRIPT_NODE, 1, null),
          tuple($math->declarationList, 0, Pha\KIND_NAMESPACE_DECLARATION),
          tuple($math->declarationList, 1, Pha\KIND_FUNCTION_DECLARATION),
          tuple($math->declarationList, 2, Pha\KIND_END_OF_FILE),
          tuple($math->declarationList, 3, null),
          tuple(
            $math->namespaceDeclaration,
            0,
            Pha\KIND_NAMESPACE_DECLARATION_HEADER,
          ),
          tuple($math->namespaceDeclaration, 1, Pha\KIND_NAMESPACE_EMPTY_BODY),
          tuple($math->namespaceDeclarationHeader, 0, Pha\KIND_NAMESPACE),
          tuple($math->namespaceDeclarationHeader, 1, Pha\KIND_QUALIFIED_NAME),
          tuple($math->namespaceToken, 0, Pha\KIND_DELIMITED_COMMENT),
          tuple($math->namespaceToken, 1, Pha\KIND_END_OF_LINE),
          tuple($math->namespaceToken, 2, Pha\KIND_TOKEN_TEXT),
          tuple($math->namespaceToken, 3, Pha\KIND_WHITESPACE),
          tuple($math->namespaceToken, 4, null),
          tuple($math->licenseComment, 0, null),
          tuple(Pha\NIL, 0, null),
        ];
      },
      (
        Pha\NillableNode $node,
        int $offset,
        ?Pha\Kind $kind,
      )[] ==> {
        // We need to test against the Kind,
        // because we have no other way to get a reference to the nth child just yet.
        $script = $fixtures->math->script;
        $child = Pha\node_get_child_at_offset($script, $node, $offset);
        expect(
          $child === Pha\NIL
            ? null
            : Pha\node_get_kind($script, Pha\as_nonnil($child)),
        )->toEqual($kind);
      },
    )
    ->test('test_node_get_child_at_offset_preconditions', ()[] ==> {
      $script = $fixtures->math->script;
      expect(() ==> Pha\node_get_child_at_offset($script, Pha\SCRIPT_NODE, -1))
        ->toThrowPhaException('expected a valid offset (0 or greater), got -1.');
    })
    ->test('test_node_get_child_at_offsetx', ()[] ==> {
      $math = $fixtures->math;
      expect(
        Pha\node_get_child_at_offsetx(
          $math->script,
          $math->namespaceDeclaration,
          0,
        ),
      )
        ->toEqual($math->namespaceDeclarationHeader);

      expect(
        () ==> Pha\node_get_child_at_offsetx(
          $math->script,
          $math->namespaceDeclaration,
          3,
        ),
      )->toThrowPhaException(
        'expected more children, the given namespace_declaration has no child at offset 3 (4th child).',
      );
    })
    ->testWith3Params(
      'test_syntax_member',
      ()[]: vec<(Pha\Syntax, Pha\Member, Pha\Kind)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(
            $math->namespaceDeclaration,
            Pha\MEMBER_NAMESPACE_HEADER,
            Pha\KIND_NAMESPACE_DECLARATION_HEADER,
          ),
          tuple(
            $math->namespaceDeclaration,
            Pha\MEMBER_NAMESPACE_BODY,
            Pha\KIND_NAMESPACE_EMPTY_BODY,
          ),
          tuple(
            $math->namespaceDeclarationHeader,
            Pha\MEMBER_NAMESPACE_KEYWORD,
            Pha\KIND_NAMESPACE,
          ),
          tuple(
            $math->namespaceDeclarationHeader,
            Pha\MEMBER_NAMESPACE_NAME,
            Pha\KIND_QUALIFIED_NAME,
          ),
        ];
      },
      (
        Pha\Syntax $syntax,
        Pha\Member $member,
        Pha\Kind $expected_kind,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(
          Pha\syntax_member($script, $syntax, $member)
            |> Pha\node_get_kind($script, $$),
        )->toEqual($expected_kind);
      },
    )
    ->test('test_syntax_member_preconditions', ()[] ==> {
      $math = $fixtures->math;
      expect(
        () ==> Pha\syntax_member(
          $math->script,
          $math->namespaceDeclaration,
          Pha\MEMBER_FUNCTION_BODY,
        ),
      )->toThrowPhaException(
        'Expected a function_declaration to get member function_body, '.
        'but got namespace_declaration.',
      );
    })
    ->testWith2Params(
      'test_node_get_children',
      ()[]: vec<(Pha\NillableNode, vec<Pha\Kind>)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\SCRIPT_NODE, vec[Pha\KIND_NODE_LIST]),
          tuple(
            $math->declarationList,
            vec[
              Pha\KIND_NAMESPACE_DECLARATION,
              Pha\KIND_FUNCTION_DECLARATION,
              Pha\KIND_END_OF_FILE,
            ],
          ),
          tuple(
            $math->namespaceDeclaration,
            vec[
              Pha\KIND_NAMESPACE_DECLARATION_HEADER,
              Pha\KIND_NAMESPACE_EMPTY_BODY,
            ],
          ),
          tuple(
            $math->namespaceToken,
            vec[
              Pha\KIND_DELIMITED_COMMENT,
              Pha\KIND_END_OF_LINE,
              Pha\KIND_TOKEN_TEXT,
              Pha\KIND_WHITESPACE,
            ],
          ),
          tuple($math->licenseComment, vec[]),
          tuple($math->endOfFileToken, vec[Pha\KIND_TOKEN_TEXT]),
          tuple(Pha\NIL, vec[]),
        ];
      },
      (
        Pha\NillableNode $node,
        vec<Pha\Kind> $kinds,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Vec\map(
          Pha\node_get_children($script, $node),
          $n ==> Pha\node_get_kind($script, $n),
        ))->toEqual($kinds);
      },
    )
    ->testWith2Params(
      'test_node_get_last_child',
      ()[]: vec<(Pha\NillableNode, vec<Pha\Kind>)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\SCRIPT_NODE, vec[Pha\KIND_NODE_LIST]),
          tuple(
            $math->declarationList,
            vec[
              Pha\KIND_NAMESPACE_DECLARATION,
              Pha\KIND_FUNCTION_DECLARATION,
              Pha\KIND_END_OF_FILE,
            ],
          ),
          tuple(
            $math->namespaceDeclaration,
            vec[
              Pha\KIND_NAMESPACE_DECLARATION_HEADER,
              Pha\KIND_NAMESPACE_EMPTY_BODY,
            ],
          ),
          tuple(
            $math->namespaceToken,
            vec[
              Pha\KIND_DELIMITED_COMMENT,
              Pha\KIND_END_OF_LINE,
              Pha\KIND_TOKEN_TEXT,
              Pha\KIND_WHITESPACE,
            ],
          ),
          tuple($math->licenseComment, vec[]),
          tuple($math->endOfFileToken, vec[Pha\KIND_TOKEN_TEXT]),
          tuple(Pha\NIL, vec[]),
        ];
      },
      (
        Pha\NillableNode $node,
        vec<Pha\Kind> $kinds_only_look_at_last,
      )[] ==> {
        $script = $fixtures->math->script;
        $last_kind = C\last($kinds_only_look_at_last);
        $last_child = Pha\node_get_last_child($script, $node);

        if ($last_kind is null) {
          expect($last_child)->toBeNil();
        } else {
          expect(Pha\node_get_kind($script, Pha\as_nonnil($last_child)))
            ->toEqual($last_kind);
        }
      },
    )
    ->test('test_node_get_last_childx', ()[] ==> {
      $math = $fixtures->math;
      expect(Pha\node_get_last_childx($math->script, $math->namespaceToken))
        ->toEqual(Pha\node_get_last_child($math->script, $math->namespaceToken));
      expect(
        () ==> Pha\node_get_last_childx($math->script, $math->licenseComment),
      )->toThrowPhaException(
        'expected at least one child, got delimited_comment without children.',
      );
    })
    ->testWith2Params(
      'test_get_last_descendant',
      ()[]: vec<(Pha\NillableNode, Pha\NillableNode)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\NIL, Pha\NIL),
          tuple(Pha\SCRIPT_NODE, $math->endOfFileTokenText),
          tuple($math->missingTypeParameterList, Pha\NIL),
          tuple($math->namespaceDeclaration, $math->newlineAfterNamespaceSemicolon),
          tuple($math->endOfFileTokenText, Pha\NIL),
        ];
      },
      (
        Pha\NillableNode $node,
        Pha\NillableNode $last_descendant,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\node_get_last_descendant($script, $node))->toEqual(
          $last_descendant,
        );
      },
    )
    ->testWith2Params(
      'test_get_last_descendant_or_self',
      ()[]: vec<(Pha\Node, Pha\Node)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\SCRIPT_NODE, $math->endOfFileTokenText),
          tuple($math->missingTypeParameterList, $math->missingTypeParameterList),
          tuple($math->namespaceDeclaration, $math->newlineAfterNamespaceSemicolon),
          tuple($math->endOfFileTokenText, $math->endOfFileTokenText),
        ];
      },
      (
        Pha\Node $node,
        Pha\Node $last_descendant,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\node_get_last_descendant_or_self($script, $node))
          ->toEqual($last_descendant);
      },
    )
    ->testWith2Params(
      'test_node_get_descendants',
      ()[]: vec<(Pha\NillableNode, vec<Pha\Node>)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(
            $math->namespaceEmptyBody,
            vec[
              $math->namespaceSemicolon,
              $math->namespaceSemicolonTextTrivium,
              $math->newlineAfterNamespaceSemicolon,
            ],
          ),
          tuple(Pha\NIL, vec[]),
        ];
      },
      (
        Pha\NillableNode $node,
        vec<Pha\Node> $descendants,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\node_get_descendants($script, $node))->toEqual($descendants);
      },
    )
    ->testWith2Params(
      'test_node_get_ancestors',
      ()[]: vec<(Pha\NillableNode, vec<Pha\Node>)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\SCRIPT_NODE, vec[Pha\SCRIPT_NODE]),
          tuple($math->declarationList, vec[Pha\SCRIPT_NODE]),
          tuple(
            $math->licenseComment,
            vec[
              $math->namespaceToken,
              $math->namespaceDeclarationHeader,
              $math->namespaceDeclaration,
              $math->declarationList,
              Pha\SCRIPT_NODE,
            ],
          ),
          tuple(Pha\NIL, vec[]),
        ];
      },
      (
        Pha\NillableNode $node,
        vec<Pha\Node> $ancestors,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\node_get_ancestors($script, $node))->toEqual($ancestors);
      },
    )
    ->testWith2Params(
      'test_syntax_get_parent',
      ()[]: vec<(Pha\Syntax, Pha\Syntax)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\SCRIPT_NODE, Pha\SCRIPT_NODE),
          tuple($math->declarationList, Pha\SCRIPT_NODE),
          tuple($math->namespaceDeclaration, $math->declarationList),
          tuple($math->namespaceDeclarationHeader, $math->namespaceDeclaration),
        ];
      },
      (
        Pha\Syntax $node,
        Pha\Syntax $parent,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\syntax_get_parent($script, $node))->toEqual($parent);
      },
    )
    ->testWith2Params(
      'test_token_get_parent',
      ()[]: vec<(Pha\Token, Pha\Syntax)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple($math->namespaceToken, $math->namespaceDeclarationHeader),
          tuple($math->endOfFileToken, $math->endOfFileSyntax),
        ];
      },
      (
        Pha\Token $node,
        Pha\Syntax $parent,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\token_get_parent($script, $node))->toEqual($parent);
      },
    )
    ->testWith2Params(
      'test_node_is_x',
      ()[]: vec<(
        Pha\NillableNode,
        shape('syntax' => bool, 'token' => bool, 'trivium' => bool /*_*/),
      )> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(
            Pha\SCRIPT_NODE,
            shape('syntax' => true, 'token' => false, 'trivium' => false),
          ),
          tuple(
            $math->declarationList,
            shape('syntax' => true, 'token' => false, 'trivium' => false),
          ),
          tuple(
            $math->missingTypeParameterList,
            shape('syntax' => true, 'token' => false, 'trivium' => false),
          ),
          tuple(
            $math->namespaceToken,
            shape('syntax' => false, 'token' => true, 'trivium' => false),
          ),
          tuple(
            $math->licenseComment,
            shape('syntax' => false, 'token' => false, 'trivium' => true),
          ),
          tuple(
            Pha\NIL,
            shape('syntax' => false, 'token' => false, 'trivium' => false),
          ),
        ];
      },
      (
        Pha\NillableNode $node,
        shape('syntax' => bool, 'token' => bool, 'trivium' => bool /*_*/) $results,
      )[] ==> {
        expect(Pha\is_syntax($node))->toEqual($results['syntax']);
        expect(Pha\is_token($node))->toEqual($results['token']);
        expect(Pha\is_trivium($node))->toEqual($results['trivium']);
      },
    )
    ->testWith2Params(
      'test_node_get_syntax_ancestors',
      ()[]: vec<(Pha\NillableNode, vec<Pha\Syntax>)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\SCRIPT_NODE, vec[Pha\SCRIPT_NODE]),
          tuple($math->declarationList, vec[Pha\SCRIPT_NODE]),
          tuple(
            $math->licenseComment,
            vec[
              $math->namespaceDeclarationHeader,
              $math->namespaceDeclaration,
              $math->declarationList,
              Pha\SCRIPT_NODE,
            ],
          ),
          tuple(Pha\NIL, vec[]),
        ];
      },
      (
        Pha\NillableNode $node,
        vec<Pha\Syntax> $ancestors,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\node_get_syntax_ancestors($script, $node))->toEqual($ancestors);
      },
    )
    ->testWith2Params(
      'test_node_get_code',
      ()[]: vec<(Pha\NillableNode, string)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\NIL, ''),
          tuple(
            $math->licenseComment,
            '/** portable-hack-ast is MIT licensed, see /LICENSE. */',
          ),
          tuple(
            $math->namespaceToken,
            "/** portable-hack-ast is MIT licensed, see /LICENSE. */\n".
            'namespace ',
          ),
          tuple(
            $math->namespaceDeclaration,
            "/** portable-hack-ast is MIT licensed, see /LICENSE. */\n".
            "namespace HTL\\Pha\\Tests\\Fixtures;\n",
          ),
          tuple(
            $math->returnStatement,
            "  return \$a > \$b ? \$a - \$b : \$b - \$a;\n",
          ),
          tuple($math->missingTypeParameterList, ''),
          tuple($math->endOfFileSyntax, ''),
        ];
      },
      (
        Pha\NillableNode $node,
        string $code,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\node_get_code($script, $node))->toEqual($code);
      },
    )
    ->testWith2Params(
      'test_token_get_text_trivium',
      ()[]: vec<(Pha\Token, Pha\Trivium)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple($math->namespaceToken, $math->namespaceTokenTextTrivium),
          tuple($math->endOfFileToken, $math->endOfFileTokenText),
        ];
      },
      (
        Pha\Token $node,
        Pha\Trivium $text_trivium,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\token_get_text_trivium($script, $node))->toEqual($text_trivium);
      },
    )
    ->testWith2Params(
      'list_get_items_of_children',
      ()[]: vec<(Pha\NillableSyntax, vec<Pha\Node>)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\NIL, vec[]),
          tuple($math->missingTypeParameterList, vec[]),
          tuple($math->parameterList, vec[$math->parameterA, $math->parameterB]),
        ];
      },
      (
        Pha\NillableSyntax $node,
        vec<Pha\Node> $children_of_items,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\list_get_items_of_children($script, $node))->toEqual(
          $children_of_items,
        );
      },
    )
    ->testWith3Params(
      'test_create_matcher',
      ()[]: vec<((function(Pha\NillableNode)[]: bool), Pha\NillableNode, bool)> ==> {
        $math = $fixtures->math;
        $script = $math->script;

        $is_always_false = Pha\create_matcher($script, vec[], vec[], vec[]);
        $is_list_or_missing =
          Pha\create_syntax_matcher($script, Pha\KIND_NODE_LIST, Pha\KIND_MISSING);
        $is_list = Pha\create_syntax_matcher($script, Pha\KIND_NODE_LIST);
        $is_missing = Pha\create_syntax_matcher($script, Pha\KIND_MISSING);

        $is_return_statement_or_minus_or_delimited_comment = Pha\create_matcher(
          $script,
          vec[Pha\KIND_RETURN_STATEMENT],
          vec[Pha\KIND_MINUS],
          vec[Pha\KIND_DELIMITED_COMMENT],
        );
        // Testing the vec-ish branch of the switch requires 8+ kinds.
        $is_operator = Pha\create_token_matcher(
          $script,
          Pha\KIND_PLUS,
          Pha\KIND_MINUS,
          Pha\KIND_STAR,
          Pha\KIND_SLASH,
          Pha\KIND_LESS_THAN,
          Pha\KIND_GREATER_THAN,
          Pha\KIND_LESS_THAN_EQUAL,
          Pha\KIND_GREATER_THAN_EQUAL,
          Pha\KIND_EQUAL_EQUAL_EQUAL,
        );

        return vec[
          tuple($is_always_false, Pha\SCRIPT_NODE, false),
          tuple($is_list_or_missing, Pha\NIL, false),
          tuple($is_list_or_missing, Pha\NIL, false),
          tuple($is_list, $math->declarationList, true),
          tuple($is_list, $math->missingTypeParameterList, false),
          tuple($is_missing, $math->declarationList, false),
          tuple($is_missing, $math->missingTypeParameterList, true),
          tuple($is_list_or_missing, $math->missingTypeParameterList, true),
          tuple($is_list_or_missing, $math->licenseComment, false),
          tuple(
            $is_return_statement_or_minus_or_delimited_comment,
            $math->returnStatement,
            true,
          ),
          tuple(
            $is_return_statement_or_minus_or_delimited_comment,
            $math->firstMinusToken,
            true,
          ),
          tuple(
            $is_return_statement_or_minus_or_delimited_comment,
            $math->licenseComment,
            true,
          ),
          tuple(
            $is_return_statement_or_minus_or_delimited_comment,
            Pha\SCRIPT_NODE,
            false,
          ),
          tuple($is_operator, $math->firstMinusToken, true),
          tuple($is_operator, $math->namespaceToken, false),
        ];
      },
      (
        (function(Pha\NillableNode)[]: bool) $is_x,
        Pha\NillableNode $node,
        bool $matches,
      )[] ==> {
        expect($is_x($node))->toEqual($matches);
      },
    )
    ->testWith3Params(
      'test_create_member_accessor',
      ()[]: vec<(Pha\Syntax, (function(Pha\Syntax)[]: Pha\Node), Pha\Node)> ==> {
        $math = $fixtures->math;
        $script = $math->script;
        return vec[
          tuple(
            $math->functionDeclaration,
            Pha\create_member_accessor(
              $script,
              Pha\MEMBER_FUNCTION_DECLARATION_HEADER,
              Pha\MEMBER_METHODISH_FUNCTION_DECL_HEADER,
            ),
            $math->functionDeclarationHeader,
          ),
          tuple(
            $math->functionDeclaration,
            Pha\create_member_accessor(
              $script,
              Pha\MEMBER_METHODISH_FUNCTION_DECL_HEADER,
              Pha\MEMBER_FUNCTION_DECLARATION_HEADER,
            ),
            $math->functionDeclarationHeader,
          ),
        ];
      },
      (
        Pha\Syntax $node,
        (function(Pha\Syntax)[]: Pha\Node) $get_member,
        Pha\Node $result,
      )[] ==> {
        expect($get_member($node))->toEqual($result);
      },
    )
    ->testWith2Params(
      'test_enum_class_label_members',
      ()[] ==> dict[
        'qualifier' => tuple(Pha\MEMBER_ENUM_CLASS_LABEL_QUALIFIER, 'Thing'),
        'hash' => tuple(Pha\MEMBER_ENUM_CLASS_LABEL_HASH, '#'),
        'expression' => tuple(Pha\MEMBER_ENUM_CLASS_LABEL_EXPRESSION, 'Label'),
      ],
      (Pha\Member $member, string $expected)[] ==> {
        list($script, $_) = Pha\parse(
          'function f(): void { Thing#Label; }',
          Pha\create_context(),
        );
        $label = Pha\create_syntax_kind_index($script)
          |> Pha\index_get_nodes_by_kind($$, Pha\KIND_ENUM_CLASS_LABEL)
          |> C\onlyx($$);
        $node = Pha\create_member_accessor($script, $member)($label);
        expect(Pha\node_get_code_compressed($script, $node))->toEqual($expected);
      },
    )
    ->test('test_ignore_trivia', ()[] ==> {
      list($script, $_) = Pha\parse(
        '/* HH_IGNORE[1234] */ function f(): void {}',
        Pha\create_context(),
      );
      $ignore = Pha\create_trivium_kind_index($script)
        |> Pha\index_get_nodes_by_kind($$, Pha\KIND_IGNORE)
        |> C\onlyx($$);
      expect(Pha\node_get_code($script, $ignore))
        ->toEqual('/* HH_IGNORE[1234] */');
    })
    ->testWith2Params(
      'test_shape_splat_members',
      ()[] ==> vec[
        tuple(Pha\MEMBER_SHAPE_SPLAT_ELLIPSIS, '...'),
        tuple(Pha\MEMBER_SHAPE_SPLAT_TYPE, 'T'),
        tuple(Pha\MEMBER_SHAPE_SPLAT_EXPRESSION_ELLIPSIS, '...'),
        tuple(Pha\MEMBER_SHAPE_SPLAT_EXPRESSION, '$s'),
      ],
      (Pha\Member $member, string $expected)[] ==> {
        if (version_compare(HHVM_VERSION, '26.12.07', '<')) {
          return;
        }
        list($script, $_) = Pha\parse(
          'type S = shape(...T); function f(): void { shape(...$s); }',
          Pha\create_context(),
        );
        $kind = Pha\member_get_syntax_kind($member);
        $syntax = Pha\create_syntax_kind_index($script)
          |> Pha\index_get_nodes_by_kind($$, $kind)
          |> C\onlyx($$);
        $node = Pha\syntax_member($script, $syntax, $member);
        expect(Pha\node_get_code_compressed($script, $node))->toEqual($expected);
      },
    )
    ->test('test_create_member_accessor_unknown_node', ()[] ==> {
      $math = $fixtures->math;
      $script = $math->script;
      $get_member =
        Pha\create_member_accessor($script, Pha\MEMBER_BINARY_OPERATOR);

      expect(() ==> $get_member($math->functionDeclaration))
        ->toThrowPhaException(
          'No syntax accessor defined for function_declaration.',
        );
    })
    ->testWith2Params(
      'test_index_get_nodes_by_kind',
      ()[]: vec<(Pha\SyntaxKind, vec<Pha\Syntax>)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\KIND_FUNCTION_DECLARATION, vec[$math->functionDeclaration]),
          tuple(Pha\KIND_REQUIRE_CLAUSE, vec[]),
          tuple(
            Pha\KIND_BINARY_EXPRESSION,
            vec[$math->ternaryCondition, $math->ternaryTrue, $math->ternaryFalse],
          ),
        ];
      },
      (
        Pha\SyntaxKind $kind,
        vec<Pha\Syntax> $nodes,
      )[] ==> {
        $math = $fixtures->math;
        expect(Pha\index_get_nodes_by_kind($math->syntaxIndex, $kind))->toEqual(
          $nodes,
        );
      },
    )
    ->testWith2Params(
      'test_token_get_text',
      ()[]: vec<(Pha\NillableToken, string)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\NIL_TOKEN, ''),
          tuple($math->namespaceSemicolon, ';'),
          tuple($math->namespaceToken, 'namespace'),
        ];
      },
      (
        Pha\NillableToken $node,
        string $text,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\token_get_text($script, $node))->toEqual($text);
      },
    )
    ->testWith2Params(
      'test_node_get_code_compressed',
      ()[]: vec<(Pha\NillableNode, string)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple($math->ternaryExpression, '$a>$b?$a-$b:$b-$a'),
          tuple($math->namespaceToken, 'namespace'),
          tuple($math->licenseComment, ''),
          tuple(Pha\NIL, ''),
        ];
      },
      (
        Pha\NillableNode $node,
        string $compressed_code,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\node_get_code_compressed($script, $node))->toEqual(
          $compressed_code,
        );
      },
    )
    ->testWith3Params(
      'test_source_range_get_line_and_column_numbers',
      ()[]: vec<(Pha\Node, (int, int), (int, int))> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(Pha\SCRIPT_NODE, tuple(0, 0), tuple(6, 0)),
          tuple($math->declarationList, tuple(0, 0), tuple(6, 0)),
          tuple($math->licenseComment, tuple(0, 0), tuple(0, 55)),
          tuple($math->newlineAfterLicenseComment, tuple(0, 55), tuple(1, 0)),
          tuple($math->functionDeclaration, tuple(2, 0), tuple(6, 0)),
          tuple($math->missingTypeParameterList, tuple(3, 13), tuple(3, 13)),
          tuple(
            $math->functionDeclarationHeaderLeftParen,
            tuple(3, 13),
            tuple(3, 14),
          ),
          tuple($math->parameterList, tuple(3, 14), tuple(3, 28)),
          tuple($math->parameterA, tuple(3, 14), tuple(3, 20)),
          tuple($math->returnStatement, tuple(4, 0), tuple(5, 0)),
        ];
      },
      (
        Pha\Node $node,
        (int, int) $start,
        (int, int) $end,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(
          Pha\node_get_source_range($script, $node)
            |> Pha\source_range_to_line_and_column_numbers($script, $$)
            |> tuple($$->getStart(), $$->getEnd()),
        )->toEqual(tuple($start, $end));
      },
    )
    ->testWith2Params(
      'test_node_get_line_and_column_numbers_at_line_start',
      ()[] ==> vec[tuple('', 0), tuple('  ', 2)],
      (string $indent, int $column)[] ==> {
        $source = "function f(): void {\n".$indent."return;\n}";
        list($script, $_ctx) = Pha\parse($source, Pha\create_context());
        $token = C\onlyx(Pha\index_get_nodes_by_kind(
          Pha\create_token_kind_index($script),
          Pha\KIND_RETURN,
        ));
        $text = Pha\token_get_text_trivium($script, $token);
        expect(Pha\node_get_code($script, $text))->toEqual('return');
        $position = Pha\node_get_line_and_column_numbers($script, $text);
        expect($position->getStart())->toEqual(tuple(1, $column));
        expect($position->getEnd())->toEqual(tuple(1, $column + 6));
      },
    )
    ->testWith3Params(
      'test_line_and_column_numbers_with_line_endings',
      ()[] ==> {
        $inputs = vec[
          tuple("\n", 1),
          tuple("\r", 1),
          tuple("\r\n", 1),
          tuple("\r\n\r\n", 2),
          tuple("\r\n\r\n\r\n", 3),
          tuple("\r\n\r\n\n\r", 4),
          tuple("\n\r\r\n", 3),
        ];
        $cases = dict[];
        foreach ($inputs as list($breaks, $line)) {
          $name = Str\replace(Str\replace($breaks, "\r", '\\r'), "\n", '\\n');
          $cases['parsed '.$name] = tuple($breaks, $line, false);
          $cases['restored '.$name] = tuple($breaks, $line, true);
        }
        return $cases;
      },
      (string $breaks, int $line, bool $restore)[] ==> {
        $source = '<?hh'.$breaks.'function f(): void {}';
        list($script, $_ctx) = Pha\parse($source, Pha\create_context());
        $raw = Pha\dematerialize_script($script);
        $restored = Pha\materialize_script(
          $raw['script'],
          Pha\materialize_context($raw['context']),
        );
        $current = $restore ? $restored : $script;
        $token = C\onlyx(Pha\index_get_nodes_by_kind(
          Pha\create_token_kind_index($current),
          Pha\KIND_FUNCTION,
        ));
        $text = Pha\token_get_text_trivium($current, $token);
        $position = Pha\node_get_line_and_column_numbers($current, $text);
        expect($position->getStart())->toEqual(tuple($line, 0));
        expect($position->getEnd())->toEqual(tuple($line, 8));
        $position = Pha\node_get_line_and_column_numbers($current, Pha\SCRIPT_NODE);
        expect($position->getStart())->toEqual(tuple(0, 0));
        expect($position->getEnd())->toEqual(tuple($line, 21));
      },
    )
    ->testWith2Params(
      'test_node_get_line_and_column_numbers_at_eof',
      ()[]: vec<(string, (int, int))> ==> {
        $cases = vec[
          tuple('', tuple(0, 0)),
          tuple("\n", tuple(1, 0)),
          tuple('function f(): void {}', tuple(0, 21)),
          tuple("function f(): void {}\n", tuple(1, 0)),
          tuple("function f(): void {}\n\n", tuple(2, 0)),
          tuple("function f(): void {}\r\n", tuple(1, 0)),
        ];
        // Older native parsers abort on a trailing standalone carriage return.
        if (version_compare(HHVM_VERSION, '26.03.28', '>=')) {
          $cases[] = tuple("function f(): void {}\r", tuple(1, 0));
          $cases[] = tuple("function f(): void {}\r\n\n\r", tuple(3, 0));
        }
        return $cases;
      },
      (string $source, (int, int) $end)[] ==> {
        list($script, $_ctx) = Pha\parse($source, Pha\create_context());
        $token = C\onlyx(Pha\index_get_nodes_by_kind(
          Pha\create_token_kind_index($script),
          Pha\KIND_END_OF_FILE_TOKEN,
        ));
        $text = Pha\token_get_text_trivium($script, $token);
        expect(Pha\node_get_code($script, $text))->toEqual('');
        $position = Pha\node_get_line_and_column_numbers($script, $text);
        expect($position->getStart())->toEqual($end);
        expect($position->getEnd())->toEqual($end);
        $position = Pha\node_get_line_and_column_numbers($script, Pha\SCRIPT_NODE);
        expect($position->getStart())->toEqual(tuple(0, 0));
        expect($position->getEnd())->toEqual($end);
      },
    )
    ->testWith4Params(
      'test_line_locations_across_many_lines',
      ()[] ==> {
        $source = "<?hh\n".Str\repeat("ab\n", 129).'last';
        list($script, $_ctx) = Pha\parse($source, Pha\create_context());
        $cases = dict[];
        $offset = 0;
        foreach (Str\split($source, "\n") as $line => $text) {
          for ($column = 0; $column <= Str\length($text); ++$column) {
            $end = Pha\_Private\source_byte_offset_from_int($offset + $column);
            foreach (vec[true, false] as $empty) {
              $start = $empty ? $end : Pha\_Private\source_byte_offset_from_int(0);
              $range = Pha\_Private\source_range_hide(tuple($start, $end));
              $cases[(string)$line.':'.(string)$column.($empty ? ' empty' : ' from start')] = tuple(
                $script,
                $range,
                $empty ? tuple($line, $column) : tuple(0, 0),
                tuple($line, $column),
              );
            }
          }
          $offset += Str\length($text) + 1;
        }
        return $cases;
      },
      (Pha\Script $script, Pha\SourceRange $range, (int, int) $start, (int, int) $end)[] ==> {
        $position = Pha\source_range_to_line_and_column_numbers($script, $range);
        expect($position->getStart())->toEqual($start);
        expect($position->getEnd())->toEqual($end);
      },
    )
    ->testWith2Params(
      'test_source_range_format',
      ()[]: vec<(Pha\SourceRange, string)> ==> {
        return vec[
          tuple(
            Pha\_Private\source_range_hide(
              tuple(Pha\_Private\source_byte_offset_from_int(0), null),
            ),
            '[0, ...]',
          ),
          tuple(
            Pha\_Private\source_range_hide(
              tuple(
                Pha\_Private\source_byte_offset_from_int(14),
                Pha\_Private\source_byte_offset_from_int(32),
              ),
            ),
            '[14, 32]',
          ),
        ];
      },
      (
        Pha\SourceRange $range,
        string $expected,
      )[] ==> {
        expect(Pha\source_range_format($range))->toEqual($expected);
      },
    )
    ->test('test_patch_node_invalid_argument', ()[] ==> {
      $math = $fixtures->math;

      // okay
      Pha\patch_node(
        $math->licenseComment,
        '// no license',
        shape('trivia' => Pha\RetainTrivia::NEITHER),
      );

      expect(
        () ==> Pha\patch_node(
          $math->licenseComment,
          '// no license',
          shape('trivia' => Pha\RetainTrivia::LEADING),
        ),
      )
        ->toThrowPhaException(
          'You may not replace a trivium with HTL\Pha\RetainTrivia::LEADING set. '.
          'This instruction does not make sense.',
        );
    })
    ->testWith2Params(
      'test_patches_apply',
      ()[]: vec<(vec<Pha\Patch>, string)> ==> {
        $tiny = $fixtures->tiny;
        $left_paren = Pha\syntax_member(
          $tiny->script,
          $tiny->functionDeclarationHeader,
          Pha\MEMBER_FUNCTION_LEFT_PAREN,
        );
        return vec[
          tuple(
            vec[
              Pha\patch_node($left_paren, '('),
              Pha\patch_node($tiny->paramaterList, 'int $a'),
            ],
            'function tiny(int $a)[]: void {}',
          ),
          tuple(
            vec[
              Pha\patch_node($tiny->paramaterList, 'int $a'),
              Pha\patch_node($left_paren, '('),
            ],
            'function tiny(int $a)[]: void {}',
          ),
          tuple(
            vec[Pha\patch_node($tiny->functionName, 'noop')],
            'function noop()[]: void {}',
          ),
          tuple(
            vec[Pha\patch_node($tiny->functionBodyLines, ' $_ = 1 + 2; ')],
            'function tiny()[]: void { $_ = 1 + 2; }',
          ),
          tuple(
            vec[Pha\patch_node(
              $tiny->functionDeclarationHeader,
              'function big()[]: void',
              shape('trivia' => Pha\RetainTrivia::BOTH),
            )],
            'function big()[]: void {}',
          ),
          tuple(
            vec[
              Pha\patch_node($tiny->paramaterList, 'int $a, int $b'),
              Pha\patch_node($tiny->functionName, 'add'),
              Pha\patch_node($tiny->contexts, '[write_props]'),
              Pha\patch_node(
                $tiny->returnType,
                'int',
                shape('trivia' => Pha\RetainTrivia::TRAILING),
              ),
              Pha\patch_node($tiny->functionBodyLines, ' return $a + $b; '),
            ],
            'function add(int $a, int $b)[write_props]: int { return $a + $b; }',
          ),
        ];
      },
      (
        vec<Pha\Patch> $patches,
        string $expected,
      )[] ==> {
        $script = $fixtures->tiny->script;
        expect(Pha\patches_apply(Pha\patches($script, ...$patches)))
          ->toEqual($expected);

        $patch_set = Pha\patches($script);

        foreach ($patches as $p) {
          $patch_set = Pha\patches_combine_without_conflict_resolution(
            vec[$patch_set, Pha\patches($script, $p)],
          );
        }

        expect(Pha\patches_apply($patch_set))->toEqual($expected);
      },
    )
    ->testWith2Params(
      'test_provide_patches_apply_overlapping_nodes',
      ()[]: vec<(vec<Pha\Patch>, string)> ==> {
        $tiny = $fixtures->tiny;
        return vec[
          tuple(
            vec[
              Pha\patch_node($tiny->functionBody, ';'),
              Pha\patch_node($tiny->functionBodyLines, ' throw new Exception(); '),
            ],
            "The following two patches conflict:\n".
            " - [24, 26]\n".
            ";\n".
            " - [25, 25]\n".
            ' throw new Exception(); ',
          ),
        ];
      },
      (
        vec<Pha\Patch> $patches,
        string $message,
      )[] ==> {
        $script = $fixtures->tiny->script;
        expect(() ==> Pha\patches($script, ...$patches))->toThrowPhaException(
          $message,
        );
      },
    )
    ->testWith2Params(
      'test_patches_combine_without_conflict_resolution',
      ()[]: vec<(vec<Pha\Patches>, string)> ==> {
        $math = $fixtures->math;
        $tiny = $fixtures->tiny;

        return vec[
          tuple(vec[], 'expected Patches, but none were provided'),
          tuple(
            vec[
              Pha\patches(
                $tiny->script,
                Pha\patch_node($tiny->functionName, 'short'),
              ),
              Pha\patches(
                $tiny->script,
                Pha\patch_node($tiny->functionName, 'long'),
              ),
            ],
            "The following two patches conflict:\n".
            " - [9, 13]\n".
            "short\n".
            " - [9, 13]\n".
            'long',
          ),
          tuple(
            vec[
              Pha\patches(
                $tiny->script,
                Pha\patch_node($tiny->functionName, 'short'),
              ),
              Pha\patches(
                $tiny->script,
                Pha\patch_node(
                  $tiny->functionDeclarationHeader,
                  'function long()[]: void ',
                ),
              ),
            ],
            "The following two patches conflict:\n".
            " - [0, 24]\n".
            "function long()[]: void \n".
            " - [9, 13]\n".
            'short',
          ),
          tuple(
            vec[
              Pha\patches(
                $math->script,
                Pha\patch_node($math->firstMinusToken, '+'),
              ),
              Pha\patches($tiny->script, Pha\patch_node($tiny->contexts, '')),
            ],
            'HTL\Pha\patches_combine_without_conflict_resolution expected that all Patches could be combined, '.
            'but one of the Patches was created for a different Script.',
          ),
        ];
      },
      (
        vec<Pha\Patches> $patches,
        string $expected_message,
      )[] ==> {
        expect(() ==> Pha\patches_combine_without_conflict_resolution($patches))
          ->toThrowPhaException($expected_message);
      },
    )
    ->test('test_returns_syntax', ()[] ==> {
      $math = $fixtures->math;
      $ternary_get_test =
        Pha\create_member_accessor($math->script, Pha\MEMBER_CONDITIONAL_TEST);
      $ternary_get_test_typed = Pha\returns_syntax($ternary_get_test);

      expect($ternary_get_test_typed($math->ternaryExpression))->toEqual(
        $ternary_get_test($math->ternaryExpression),
      );

      $ternary_get_colon_ill_typed =
        Pha\create_member_accessor($math->script, Pha\MEMBER_CONDITIONAL_COLON)
        |> Pha\returns_syntax($$);

      expect(() ==> $ternary_get_colon_ill_typed($math->ternaryExpression))
        ->toThrowPhaException('HTL\Pha\as_syntax expected a Syntax, got Token.');
    })
    ->test('test_returns_token', ()[] ==> {
      $math = $fixtures->math;
      $ternary_get_colon =
        Pha\create_member_accessor($math->script, Pha\MEMBER_CONDITIONAL_COLON);
      $ternary_get_colon_typed = Pha\returns_token($ternary_get_colon);

      expect($ternary_get_colon_typed($math->ternaryExpression))->toEqual(
        $ternary_get_colon($math->ternaryExpression),
      );

      $ternary_get_test_ill_typed =
        Pha\create_member_accessor($math->script, Pha\MEMBER_CONDITIONAL_TEST)
        |> Pha\returns_token($$);

      expect(() ==> $ternary_get_test_ill_typed($math->ternaryExpression))
        ->toThrowPhaException('HTL\Pha\as_token expected a Token, got Syntax.');
    })
    ->testWith2Params(
      'test_node_is_token_text_trivium',
      ()[]: vec<(Pha\NillableNode, bool)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple($math->endOfFileTokenText, true),
          tuple($math->namespaceTokenTextTrivium, true),
          tuple($math->namespaceSemicolonTextTrivium, true),
          tuple($math->endOfFileToken, false),
          tuple($math->newlineAfterLicenseComment, false),
          tuple($math->licenseComment, false),
          tuple(Pha\NIL, false),
        ];
      },
      (
        Pha\NillableNode $node,
        bool $expected,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\node_is_token_text_trivium($script, $node))->toEqual($expected);
      },
    )
    ->testWith2Params(
      'test_node_get_code_without_leading_or_trailing_trivia',
      ()[]: vec<(Pha\NillableNode, string)> ==> {
        $math = $fixtures->math;
        return vec[
          tuple(
            $math->functionDeclarationHeader,
            'function math(int $a, int $b)[]: int',
          ),
          tuple($math->parameterList, 'int $a, int $b'),
          tuple($math->parameterA, 'int $a'),
          tuple(
            $math->functionBody,
            "{\n  return \$a > \$b ? \$a - \$b : \$b - \$a;\n}",
          ),
          tuple($math->newlineAfterLicenseComment, ''),
          tuple($math->missingTypeParameterList, ''),
          tuple(Pha\NIL, ''),
        ];
      },
      (
        Pha\NillableNode $node,
        string $expected,
      )[] ==> {
        $script = $fixtures->math->script;
        expect(Pha\node_get_code_without_leading_or_trailing_trivia($script, $node))
          ->toEqual($expected);
      },

    )
    ->testWith3Params(
      'test_source_range_overlaps_boundaries',
      ()[]: vec<((int, ?int), (int, ?int), bool)> ==> vec[
        tuple(tuple(0, 18), tuple(0, 0), false),
        tuple(tuple(0, 18), tuple(18, 18), false),
        tuple(tuple(0, 18), tuple(9, 9), true),
        tuple(tuple(0, 18), tuple(19, 19), false),
        tuple(tuple(0, 0), tuple(0, 0), false),
        tuple(tuple(0, 0), tuple(1, 1), false),
        tuple(tuple(0, 18), tuple(18, 20), false),
        tuple(tuple(0, 18), tuple(19, 20), false),
        tuple(tuple(0, 18), tuple(17, 20), true),
        tuple(tuple(0, 18), tuple(0, 18), true),
        tuple(tuple(0, 18), tuple(2, 16), true),
        tuple(tuple(0, null), tuple(0, 0), false),
        tuple(tuple(0, null), tuple(9, 9), true),
        tuple(tuple(0, null), tuple(0, null), true),
        tuple(tuple(0, 18), tuple(18, null), false),
      ],
      ((int, ?int) $a, (int, ?int) $b, bool $expected)[] ==> {
        list($a_range, $b_range) = Vec\map(
          vec[$a, $b],
          $range ==> {
            list($start, $end) = $range;
            return tuple(
              Pha\_Private\source_byte_offset_from_int($start),
              $end is null ? null : Pha\_Private\source_byte_offset_from_int($end),
            )
              |> Pha\_Private\source_range_hide($$);
          },
        );
        expect(Pha\source_range_overlaps($a_range, $b_range))->toEqual($expected);
        expect(Pha\source_range_overlaps($b_range, $a_range))->toEqual($expected);
      },
    )
    ->testWith3Params(
      'test_patch_tokenless_syntax_with_trivia_retention',
      ()[] ==> {
        list($script, $_ctx) = Pha\parse('<?hh namespace', Pha\create_context());
        $body = C\onlyx(Pha\index_get_nodes_by_kind(
          Pha\create_syntax_kind_index($script),
          Pha\KIND_NAMESPACE_BODY,
        ));
        $missing = C\findx(
          Pha\node_get_descendants($script, $body),
          Pha\is_missing<>,
        );

        $cases = dict[];
        foreach (Pha\RetainTrivia::getValues() as $mode) {
          $cases['body '.(string)$mode] = tuple($script, $body, $mode);
          $cases['missing '.(string)$mode] = tuple($script, $missing, $mode);
        }
        return $cases;
      },
      (Pha\Script $script, Pha\Node $node, Pha\RetainTrivia $mode)[] ==> {
        expect(Pha\patches_apply(Pha\patches(
          $script,
          Pha\patch_node($node, '{}', shape('trivia' => $mode)),
        )))->toEqual('<?hh namespace{}');
      },
    )
    ->testWith2Params(
      'test_patch_token_with_leading_and_trailing_comments',
      ()[]: vec<(Pha\RetainTrivia, string)> ==> vec[
        tuple(Pha\RetainTrivia::NEITHER, 'g'),
        tuple(Pha\RetainTrivia::LEADING, '/* leading */ g'),
        tuple(Pha\RetainTrivia::TRAILING, 'g /* trailing */'),
        tuple(Pha\RetainTrivia::BOTH, '/* leading */ g /* trailing */'),
      ],
      (Pha\RetainTrivia $mode, string $replacement)[] ==> {
        list($script, $_ctx) = Pha\parse(
          "<?hh function\n/* leading */ f /* trailing */(): void {}",
          Pha\create_context(),
        );
        $name = C\findx(
          Pha\script_get_tokens($script),
          $node ==> Pha\node_get_code_without_leading_or_trailing_trivia(
            $script,
            $node,
          ) ===
            'f',
        );
        expect(Pha\patches_apply(Pha\patches(
          $script,
          Pha\patch_node($name, 'g', shape('trivia' => $mode)),
        )))->toEqual("<?hh function\n".$replacement.'(): void {}');
      },
    )
    ->testWith3Params(
      'test_patches_insert_at_eof',
      ()[] ==> {
        $source = '<?hh function f(): void {}';
        list($script, $_ctx) = Pha\parse($source, Pha\create_context());
        $tokens = Pha\script_get_tokens($script);
        $eof = C\lastx($tokens);
        $close_brace = $tokens[C\count($tokens) - 2];
        $first = Pha\patch_node($eof, ' // first');
        $second = Pha\patch_node($eof, ' // second');

        $cases = dict[];
        foreach (
          dict[
            'script' => tuple(Pha\patch_node(Pha\SCRIPT_NODE, '<?hh // replaced'), '<?hh // replaced'),
            'close brace' => tuple(Pha\patch_node($close_brace, '/*end*/}'), '<?hh function f(): void {/*end*/}'),
          ] as $name => list($replace, $expected)
        ) {
          $cases[$name.' replace first'] = tuple($script, vec[$replace, $first], $expected.' // first');
          $cases[$name.' insert first'] = tuple($script, vec[$first, $replace], $expected.' // first');
        }
        $cases['first then second'] = tuple($script, vec[$first, $second], $source.' // first // second');
        $cases['second then first'] = tuple($script, vec[$second, $first], $source.' // second // first');
        return $cases;
      },
      (Pha\Script $script, vec<Pha\Patch> $patches, string $expected)[] ==> {
        expect(Pha\patches_apply(Pha\patches($script, ...$patches)))->toEqual($expected);
        expect(
          Pha\patches_combine_without_conflict_resolution(
            Vec\map($patches, $patch ==> Pha\patches($script, $patch)),
          )
            |> Pha\patches_apply($$),
        )->toEqual($expected);
      },
    )
    ->test('test_patches_insert_at_eof_with_other_edits', ()[] ==> {
      $source = '<?hh function f(): void {}';
      list($script, $_ctx) = Pha\parse($source, Pha\create_context());
      $tokens = Pha\script_get_tokens($script);
      $eof = C\lastx($tokens);
      $close_brace = $tokens[C\count($tokens) - 2];
      $first = Pha\patch_node($eof, ' // first');
      $second = Pha\patch_node($eof, ' // second');

      expect(Pha\patches_apply(Pha\patches(
        $script,
        $second,
        Pha\patch_node(Pha\SCRIPT_NODE, '<?hh // replaced'),
        $first,
      )))->toEqual('<?hh // replaced // second // first');
      expect(Pha\patches_apply(Pha\patches(
        $script,
        Pha\patch_node($tokens[C\count($tokens) - 3], '['),
        Pha\patch_node($close_brace, ']'),
      )))->toEqual('<?hh function f(): void []');
      expect(
        () ==> Pha\patches(
          $script,
          Pha\patch_node(Pha\SCRIPT_NODE, '<?hh // replaced'),
          Pha\patch_node($close_brace, '}'),
        ),
      )->toThrowPhaException('The following two patches conflict:');
    })
    ->testWith3Params(
      'test_patches_insert_at_replacement_start',
      ()[] ==> {
        list($script, $_ctx) = Pha\parse(
          'function f(): int { return 1; }',
          Pha\create_context(),
        );
        $function = C\onlyx(Pha\index_get_nodes_by_kind(
          Pha\create_syntax_kind_index($script),
          Pha\KIND_FUNCTION_DECLARATION,
        ));
        $attributes = Pha\syntax_member(
          $script,
          $function,
          Pha\MEMBER_FUNCTION_ATTRIBUTE_SPEC,
        );
        $header = Pha\syntax_member(
          $script,
          $function,
          Pha\MEMBER_FUNCTION_DECLARATION_HEADER,
        );
        $insert = Pha\patch_node($attributes, "<<__Memoize>>\n");
        $expected = "<<__Memoize>>\nfunction cached(): int { return 1; }";

        $cases = dict[];
        foreach (
          dict[
            'header' => Pha\patch_node($header, 'function cached(): int '),
            'script' => Pha\patch_node(Pha\SCRIPT_NODE, 'function cached(): int { return 1; }'),
          ] as $name => $replace
        ) {
          $cases[$name.' insert first'] = tuple($script, vec[$insert, $replace], $expected);
          $cases[$name.' replace first'] = tuple($script, vec[$replace, $insert], $expected);
        }
        return $cases;
      },
      (Pha\Script $script, vec<Pha\Patch> $patches, string $expected)[] ==> {
        expect(Pha\patches_apply(Pha\patches($script, ...$patches)))->toEqual($expected);
        expect(
          Pha\patches_combine_without_conflict_resolution(
            Vec\map($patches, $patch ==> Pha\patches($script, $patch)),
          )
            |> Pha\patches_apply($$),
        )->toEqual($expected);
      },
    );
}

async function parse_fixture_async(
  string $fixture,
)[defaults]: Awaitable<Pha\Script> {
  $file = File\open_read_only(__DIR__.'/fixtures/'.$fixture);
  using ($file->closeWhenDisposed(), $file->tryLockx(File\LockType::SHARED)) {
    $source = await $file->readAllAsync();
  }

  // The tests for tiny.hack were written before the license header
  // and the trailing newline was added.
  // This operation, which chops and takes the center, restores the tests
  // without altering them.
  if ($fixture === '002_tiny.hack') {
    $source = Str\split($source, "\n")[1];
  }
  $ctx = Pha\create_context();
  list($script, $ctx) = Pha\parse($source, $ctx);

  return $script;
}
