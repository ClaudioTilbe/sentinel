CREATE PROCEDURE [notifications].[UserMedia_Update]
    @Id BIGINT,
    @Destination NVARCHAR(512),
    @MinimumSeverity INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    SET @Destination = NULLIF(TRIM(@Destination), N'');

    IF @Destination IS NULL
        THROW 58013, 'Destination is required.', 1;

    IF @MinimumSeverity IS NULL
        OR @MinimumSeverity NOT IN (1, 2, 3, 4, 5)
        THROW 58014, 'Invalid minimum severity.', 1;

    DECLARE @OwnTransaction BIT = 0;
    DECLARE @Changed BIT = 0;

    BEGIN TRY

        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @OwnTransaction = 1;
        END;

        --------------------------------------------------------
        -- Validate and lock user media.
        --------------------------------------------------------

        IF NOT EXISTS
        (
            SELECT 1

            FROM [notifications].[UserMedia]
                WITH (UPDLOCK, HOLDLOCK)

            WHERE [Id] = @Id
        )
            THROW 58018, 'User media does not exist.', 1;

        --------------------------------------------------------
        -- Update only when values change.
        --------------------------------------------------------

        UPDATE UM

        SET
            [Destination] = @Destination,
            [MinimumSeverity] = @MinimumSeverity

        FROM [notifications].[UserMedia] AS UM

        WHERE
            UM.[Id] = @Id

            AND EXISTS
            (
                SELECT
                    CONVERT(VARBINARY(MAX), @Destination),
                    @MinimumSeverity

                EXCEPT

                SELECT
                    CONVERT(VARBINARY(MAX), UM.[Destination]),
                    UM.[MinimumSeverity]
            );

        IF @@ROWCOUNT > 0
            SET @Changed = 1;

        IF @OwnTransaction = 1
            COMMIT TRANSACTION;

        SELECT
            @Id AS [Id],
            @Changed AS [Changed];

    END TRY
    BEGIN CATCH

        IF @OwnTransaction = 1 AND XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 58016, 'User media destination already exists.', 1;

        THROW;

    END CATCH;
END;
GO