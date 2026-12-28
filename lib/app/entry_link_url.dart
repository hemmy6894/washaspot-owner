Uri ownerEntryRootUri() {
  var path = Uri.base.path;
  if (path.endsWith('/invitation')) {
    path = path.substring(0, path.length - 'invitation'.length);
  }
  if (!path.endsWith('/')) path = '$path/';
  return Uri(path: path);
}
