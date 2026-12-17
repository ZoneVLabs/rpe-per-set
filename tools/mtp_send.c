/* Send one file into one MTP folder by id (libmtp): mtp_send <local> <remote name> <parent folder id>.
   mtp-sendfile cannot resolve a path such as GARMIN/Apps on a Forerunner 265 (it falls back to the root, which
   Garmin refuses with PTP error 2002), so the folder is given by its id (see install.sh). */
#include <libmtp.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>

int main(int argc, char **argv) {
  if (argc != 4) { fprintf(stderr, "usage: send <local> <name> <parent id>\n"); return 2; }
  struct stat st;
  if (stat(argv[1], &st) != 0) { perror("stat"); return 2; }
  LIBMTP_Init();
  LIBMTP_mtpdevice_t *dev = LIBMTP_Get_First_Device();
  if (!dev) { fprintf(stderr, "no device\n"); return 1; }
  uint32_t parent = (uint32_t)strtoul(argv[3], NULL, 10);
  LIBMTP_file_t *meta = LIBMTP_Get_Filemetadata(dev, parent);
  uint32_t storage = meta ? meta->storage_id : dev->storage->id;
  if (meta) { printf("parent: %s (storage %u)\n", meta->filename, storage); LIBMTP_destroy_file_t(meta); }
  LIBMTP_file_t *f = LIBMTP_new_file_t();
  f->filename = strdup(argv[2]);
  f->filesize = (uint64_t)st.st_size;
  f->filetype = LIBMTP_FILETYPE_UNKNOWN;
  f->parent_id = parent;
  f->storage_id = storage;
  int r = LIBMTP_Send_File_From_File(dev, argv[1], f, NULL, NULL);
  if (r != 0) { LIBMTP_Dump_Errorstack(dev); LIBMTP_Clear_Errorstack(dev); }
  else printf("sent %s (%llu bytes) as id %u\n", argv[2], (unsigned long long)st.st_size, f->item_id);
  LIBMTP_destroy_file_t(f);
  LIBMTP_Release_Device(dev);
  return r == 0 ? 0 : 1;
}
