CREATE PROCEDURE [distributed].[AgentRegistration_Create]
    @HostId BIGINT,
    @CredentialId BIGINT = NULL,
    @HeartbeatIntervalSeconds INT = 30,
    @IsEnabled BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @HeartbeatIntervalSeconds IS NULL
        OR @HeartbeatIntervalSeconds <= 0
        THROW 56006, 'Invalid heartbeat interval.', 1;

    IF @IsEnabled IS NULL
        THROW 56007, 'Enabled status is required.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Id BIGINT;
    DECLARE @RegistrationId UNIQUEIDENTIFIER = NEWID();

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        IF NOT EXISTS
        (
            SELECT 1
            FROM [monitoring].[Hosts] WITH (HOLDLOCK)
            WHERE [Id] = @HostId
        )
            THROW 51006, 'Host does not exist.', 1;

        IF @CredentialId IS NOT NULL
            AND NOT EXISTS
            (
                SELECT 1
                FROM [security].[Credentials] WITH (HOLDLOCK)
                WHERE
                    [Id] = @CredentialId
                    AND [IsEnabled] = 1
                    AND [CredentialType] IN (7, 8)
            )
            THROW 56008, 'Invalid or unavailable distributed node credential.', 1;

        INSERT INTO [distributed].[AgentRegistrations]
        (
            [HostId],
            [RegistrationId],
            [CredentialId],
            [HeartbeatIntervalSeconds],
            [IsEnabled]
        )
        VALUES
        (
            @HostId,
            @RegistrationId,
            @CredentialId,
            @HeartbeatIntervalSeconds,
            @IsEnabled
        );

        SET @Id = CONVERT(BIGINT, SCOPE_IDENTITY());

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @HostId AS [HostId],
            @RegistrationId AS [RegistrationId];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1
            AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 56024, 'Host or agent registration identifier already registered.', 1;

        THROW;

    END CATCH;
END;
GO