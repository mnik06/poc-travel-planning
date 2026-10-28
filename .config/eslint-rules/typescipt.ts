import type { Linter } from 'eslint'

export const typescriptRules: Linter.Config['rules'] = {
  '@typescript-eslint/no-unsafe-return': 'off',
  '@typescript-eslint/restrict-template-expressions': 'error',
  '@typescript-eslint/no-floating-promises': 'off',
  '@typescript-eslint/no-unused-vars': ['error', { ignoreRestSiblings: true }],
  '@typescript-eslint/explicit-module-boundary-types': 'off',
  '@typescript-eslint/no-explicit-any': 'off',
  '@typescript-eslint/no-unnecessary-condition': 'off',
  '@typescript-eslint/no-unnecessary-boolean-literal-compare': 'off',
  '@typescript-eslint/no-useless-default-assignment': 'off',

  // Start Remove when strict: true
  '@typescript-eslint/prefer-nullish-coalescing': 'off',
  '@typescript-eslint/no-unsafe-member-access': 'off',
  '@typescript-eslint/no-unsafe-assignment': 'off',
  '@typescript-eslint/no-unsafe-call': 'off',
  '@typescript-eslint/no-unsafe-argument': 'off',
  '@typescript-eslint/no-unsafe-enum-comparison': 'off',
  // End remove when strict: true

  '@typescript-eslint/naming-convention': [
    'error',
    {
      selector: 'interface',
      format: ['PascalCase'],
      prefix: ['I']
    },
    {
      selector: 'typeAlias',
      format: ['PascalCase'],
      prefix: ['T']
    },
    {
      selector: 'enum',
      format: ['PascalCase'],
      prefix: ['E']
    }
  ]
}
