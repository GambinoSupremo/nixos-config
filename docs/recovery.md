# Recovery checklist

## A new system fails to boot

Choose an earlier working generation in Limine. Confirm that the monitors,
network and home folder work. Read the last maintenance log before trying
another change. Keep the working generation while investigating.

## A drive is lost

1. Confirm access to the public configuration, dotfiles, private settings
   and wallpapers from another device. Keep recovery keys outside the PC.
2. Verify the backup date and available restore locations before modifying a disk.
3. Review the hardware configuration for the replacement disk. Its identifiers
   will differ. Follow the [installation notes](workflow.md#fresh-install).
4. Restore personal files separately. Check the vault, game saves, local art,
   project files and application profiles before resuming automatic sync.
5. Verify the monitor identities, audio, VPN, login and backup schedule.

## Test recovery without overwriting anything

The nightly job copies the NAS personal share to encrypted cloud storage.
Its pre-sync step first copies selected local folders to `Backups/gavos` on that
share: documents, pictures, local-only projects and game saves. A successful run alone cannot prove coverage.

Pick one harmless backed-up file, restore to a separate empty folder and
compare its content with the original. Record the date and result privately.
Keep encryption credentials and remote configuration outside public repos.
