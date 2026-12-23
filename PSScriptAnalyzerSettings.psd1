@{
    Severity = @('Error', 'Warning')
    IncludeRules = @(
        'PSAvoidUsingCmdletAliases',
        'PSAvoidUsingEmptyCatchBlock',
        'PSAvoidUsingPlainTextForPassword',
        'PSAvoidUsingUsernameAndAndPasswordParams',
        'PSUseDeclaredVarsMoreThanAssignments'
    )
    ExcludeRules = @()
}
