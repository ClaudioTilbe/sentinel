CREATE PROCEDURE [discovery].[DiscoveryCheck_Create]
    @DiscoveryRuleId BIGINT,
    @Name NVARCHAR(128),
    @CheckType INT,
    @Port INT = NULL,
    @CredentialId BIGINT = NULL,
    @ParametersJson NVARCHAR(MAX) = NULL,
    @TimeoutSeconds INT = 5,
    @IsEnabled BIT = 1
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

    IF @IsEnabled IS NULL
        THROW 57028, 'Enabled flag is required.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @RuleStatus INT;
    DECLARE @Id BIGINT;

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

        IF @CredentialId IS NOT NULL
            AND NOT EXISTS
            (
                SELECT 1
                FROM [security].[Credentials] WITH (HOLDLOCK)
                WHERE [Id] = @CredentialId
            )
            THROW 51017, 'Credential does not exist.', 1;

        INSERT INTO [discovery].[DiscoveryChecks]
        (
            [DiscoveryRuleId],
            [CredentialId],
            [Name],
            [CheckType],
            [Port],
            [ParametersJson],
            [TimeoutSeconds],
            [IsEnabled]
        )
        VALUES
        (
            @DiscoveryRuleId,
            @CredentialId,
            @Name,
            @CheckType,
            @Port,
            @ParametersJson,
            @TimeoutSeconds,
            @IsEnabled
        );

        SET @Id = CONVERT(BIGINT, SCOPE_IDENTITY());

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT @Id AS [Id];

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