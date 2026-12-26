CREATE PROCEDURE [notifications].[Alert_Cancel]
    @Id BIGINT,
    @Reason NVARCHAR(2048) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Status INT;
    DECLARE @Changed BIT = 0;
    DECLARE @NowUtc DATETIME2(7);

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        SELECT @Status = [Status]

        FROM [notifications].[Alerts]
            WITH (UPDLOCK, HOLDLOCK)

        WHERE [Id] = @Id;

        IF @Status IS NULL
            THROW 58070, 'Alert does not exist.', 1;

        IF @Status NOT IN (0, 4, 5)
            THROW 58071, 'Alert cannot be cancelled in its current state.', 1;

        --------------------------------------------------------
        -- Cancel pending or scheduled alert.
        --------------------------------------------------------

        IF @Status IN (0, 4)
        BEGIN

            SET @NowUtc = SYSUTCDATETIME();

            UPDATE [notifications].[Alerts]

            SET
                [Status] = 5,

                [CompletedAtUtc] =
                    CASE
                        WHEN @NowUtc < [CreatedAtUtc]
                            THEN [CreatedAtUtc]
                        ELSE @NowUtc
                    END,

                [NextAttemptAtUtc] = NULL,
                [LockToken] = NULL,
                [LockedUntilUtc] = NULL,

                [LastError] = COALESCE
                (
                    NULLIF(TRIM(@Reason), N''),
                    N'Alert cancelled.'
                )

            WHERE [Id] = @Id;

            SET @Changed = 1;

        END;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            5 AS [Status],
            @Changed AS [Changed];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO