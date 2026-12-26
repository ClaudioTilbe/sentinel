CREATE PROCEDURE [discovery].[DiscoveryCheck_Update]
    @DiscoveryRuleId BIGINT,
    @Id BIGINT,
    @Name NVARCHAR(128),
    @CheckType INT,
    @Port INT = NULL,
    @CredentialId BIGINT = NULL,
    @ParametersJson NVARCHAR(MAX) = NULL,
    @TimeoutSeconds INT = 5
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Name = NULLIF(TRIM(@Name), N'');

    IF @Name IS NULL
        THROW 57020, 'Discovery check name is required.', 1;

    IF @CheckType IS NULL
        OR @CheckType NOT IN (1, 2, 3, 4, 5)
        THROW 57021, 'Invalid discovery check type.', 1;

    IF @Port IS NOT NULL
        AND @Port NOT BETWEEN 1 AND 65535
        THROW 57022, 'Invalid port number.', 1;

    IF @CheckType = 1 AND @Port IS NOT NULL
        THROW 57023, 'ICMP checks cannot specify a port.', 1;

    IF @CheckType <> 1 AND @Port IS NULL
        THROW 57024, 'A port is required for this check type.', 1;

    IF @CheckType = 1 AND @CredentialId IS NOT NULL
        THROW 57025, 'ICMP checks cannot specify credentials.', 1;

    IF @TimeoutSeconds IS NULL OR @TimeoutSeconds <= 0
        THROW 57026, 'Invalid discovery check timeout.', 1;

    IF @ParametersJson IS NOT NULL
        AND ISJSON(@ParametersJson) <> 1
        THROW 57027, 'Invalid discovery check parameters JSON.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @RuleStatus INT;
    DECLARE @CurrentCheckType INT;
    DECLARE @CurrentPort INT;
    DECLARE @CurrentCredentialId BIGINT;
    DECLARE @CurrentParametersJson NVARCHAR(MAX);
    DECLARE @DefinitionChanged BIT = 0;
    DECLARE @Changed BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT @RuleStatus = [Status]

        FROM [discovery].[DiscoveryRules]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @DiscoveryRuleId;

        IF @RuleStatus IS NULL
            THROW 57011, 'Discovery rule does not exist.', 1;

        IF @RuleStatus = 1
            THROW 57012, 'Discovery rule is currently running.', 1;

        SELECT
            @CurrentCheckType = [CheckType],
            @CurrentPort = [Port],
            @CurrentCredentialId = [CredentialId],
            @CurrentParametersJson = [ParametersJson]

        FROM [discovery].[DiscoveryChecks]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE
            [Id] = @Id
            AND [DiscoveryRuleId] = @DiscoveryRuleId;

        IF @CurrentCheckType IS NULL
            THROW 57030, 'Discovery check does not exist.', 1;

        IF @CredentialId IS NOT NULL
            AND NOT EXISTS
            (
                SELECT 1
                FROM [security].[Credentials] WITH (HOLDLOCK)
                WHERE [Id] = @CredentialId
            )
            THROW 51017, 'Credential does not exist.', 1;

        IF EXISTS
        (
            SELECT
                @CurrentCheckType,
                @CurrentPort,
                @CurrentCredentialId,
                CONVERT(VARBINARY(MAX), @CurrentParametersJson)

            EXCEPT

            SELECT
                @CheckType,
                @Port,
                @CredentialId,
                CONVERT(VARBINARY(MAX), @ParametersJson)
        )
            SET @DefinitionChanged = 1;

        IF @DefinitionChanged = 1
            AND EXISTS
            (
                SELECT 1
                FROM [discovery].[DiscoveredServices]
                    WITH (UPDLOCK, HOLDLOCK)
                WHERE [DiscoveryCheckId] = @Id
            )
            THROW 57031, 'Discovery check definition cannot be changed while discovered services exist.', 1;

        UPDATE C
        SET
            [Name] = @Name,
            [CheckType] = @CheckType,
            [Port] = @Port,
            [CredentialId] = @CredentialId,
            [ParametersJson] = @ParametersJson,
            [TimeoutSeconds] = @TimeoutSeconds

        FROM [discovery].[DiscoveryChecks] AS C

        WHERE
            C.[Id] = @Id
            AND C.[DiscoveryRuleId] = @DiscoveryRuleId

            AND EXISTS
            (
                SELECT
                    CONVERT(VARBINARY(MAX), C.[Name]),
                    C.[CheckType],
                    C.[Port],
                    C.[CredentialId],
                    CONVERT(VARBINARY(MAX), C.[ParametersJson]),
                    C.[TimeoutSeconds]

                EXCEPT

                SELECT
                    CONVERT(VARBINARY(MAX), @Name),
                    @CheckType,
                    @Port,
                    @CredentialId,
                    CONVERT(VARBINARY(MAX), @ParametersJson),
                    @TimeoutSeconds
            );

        IF @@ROWCOUNT > 0
            SET @Changed = 1;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @Changed AS [Changed],
            @DefinitionChanged AS [DefinitionChanged];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 57029, 'Discovery check name already exists within the rule.', 1;

        THROW;

    END CATCH;
END;
GO